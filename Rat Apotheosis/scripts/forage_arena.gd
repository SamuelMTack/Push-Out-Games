extends Node2D
class_name ForageArena

## Top-Down Real-Time Rat Swarm Foraging Arena:
## - Alpha Rat smoothly chases your cursor while recruited Rat Friends flow behind in a writhing boid swarm
## - Devour 6 food types to grow swarm size & recruit specialized Plague/Fury/Oracle/Crown rats
## - Dodge snapping mouse traps & patrolling danger shadows
## - Once swarm >= level threshold, enter the glowing Boss Portal (or keep eating for bigger HP & higher-tier cards!)

signal swarm_updated
signal boss_portal_entered

var active: bool = false

var _time: float = 0.0
var _cursor_pos: Vector2 = Vector2(640.0, 420.0)
var _frenzy_timer: float = 0.0
var _portal_unlocked_announced: bool = false
var _portal_enter_charge: float = 0.0
var _hit_grace: float = 0.0

# Swarm agents: index 0 is the Crowned Alpha Rat!
var _rats: Array[Dictionary] = []
var _foods: Array[Dictionary] = []
var _traps: Array[Dictionary] = []
var _patrols: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _food_spawn_timer: float = 0.0


func start_level(level_idx: int) -> void:
	active = true
	visible = true
	_time = 0.0
	_frenzy_timer = 0.0
	_portal_unlocked_announced = false
	_portal_enter_charge = 0.0
	_hit_grace = 0.6

	_rats.clear()
	_foods.clear()
	_traps.clear()
	_patrols.clear()
	_particles.clear()
	_popups.clear()

	var vp := _arena_rect()
	var spawn_c := Vector2(vp.position.x + vp.size.x * 0.24, vp.position.y + vp.size.y * 0.56)
	_cursor_pos = spawn_c + Vector2(90.0, 0.0)

	# Spawn Alpha Rat + any veteran rats carried over in RatData.swarm_size!
	_spawn_rat(spawn_c, "alpha")
	for _i in range(maxi(0, RatData.swarm_size - 1)):
		var off := Vector2(randf_range(-42.0, 42.0), randf_range(-42.0, 42.0))
		_spawn_rat(spawn_c + off, "normal")

	var lvl: Dictionary = RatData.get_level(level_idx)
	var portal_pos := _portal_pos()

	# Spawn initial rich spread of foods
	for _i in range(9):
		_spawn_random_food()

	# Spawn spring mouse traps safely away from start & portal
	var trap_n: int = int(lvl.get("trap_count", 4))
	for _i in range(trap_n):
		var p := _random_safe_pos(spawn_c, portal_pos, 150.0)
		_traps.append({
			"pos": p,
			"rot": randf_range(-0.35, 0.35),
			"armed": true,
			"reset_timer": 0.0,
		})

	# Spawn patrolling sweeper/cat shadows
	var pat_n: int = int(lvl.get("patrol_count", 1))
	for k in range(pat_n):
		var a := _random_safe_pos(spawn_c, portal_pos, 130.0)
		var b := _random_safe_pos(spawn_c, portal_pos, 130.0)
		if a.distance_to(b) < 220.0:
			b = Vector2(vp.end.x - 140.0, vp.position.y + 160.0 + float(k) * 110.0)
		_patrols.append({
			"a": a,
			"b": b,
			"pos": a.lerp(b, 0.5),
			"phase": float(k) * 1.9,
			"speed": 0.52 + float(level_idx) * 0.14,
			"radius": 34.0 + float(level_idx) * 3.0,
		})

	swarm_updated.emit()
	queue_redraw()


func stop_foraging() -> void:
	active = false
	visible = false


func _arena_rect() -> Rect2:
	var vp := get_viewport_rect().size
	if vp.x < 100.0:
		vp = Vector2(1280.0, 720.0)
	return Rect2(26.0, 92.0, vp.x - 52.0, vp.y - 116.0)


func _portal_pos() -> Vector2:
	var r := _arena_rect()
	return Vector2(r.end.x - 95.0, r.position.y + r.size.y * 0.50)


func _random_safe_pos(avoid_a: Vector2, avoid_b: Vector2, min_dist: float) -> Vector2:
	var r := _arena_rect()
	for _attempt in range(25):
		var p := Vector2(randf_range(r.position.x + 65.0, r.end.x - 65.0), randf_range(r.position.y + 55.0, r.end.y - 55.0))
		if p.distance_to(avoid_a) >= min_dist and p.distance_to(avoid_b) >= min_dist:
			return p
	return r.get_center()


func _spawn_rat(pos: Vector2, variant: String) -> void:
	if _rats.size() >= 110:
		return # Keep rendering buttery 60fps even if RatData.swarm_size grows past 110!
	_rats.append({
		"pos": pos,
		"vel": Vector2(randf_range(-40.0, 40.0), randf_range(-40.0, 40.0)),
		"angle": 0.0,
		"variant": variant,
		"seed": randf() * TAU,
		"tail_wiggle": randf() * TAU,
		"size": 1.24 if variant == "alpha" else randf_range(0.86, 1.04),
	})


func _spawn_random_food() -> void:
	var total_w: int = 0
	for f in RatData.FOODS:
		total_w += int(f["weight"])
	var roll: int = randi() % maxi(total_w, 1)
	var chosen: Dictionary = RatData.FOODS[0]
	var acc: int = 0
	for f in RatData.FOODS:
		acc += int(f["weight"])
		if roll < acc:
			chosen = f
			break

	var r := _arena_rect()
	var portal := _portal_pos()
	var p := Vector2(randf_range(r.position.x + 56.0, r.end.x - 56.0), randf_range(r.position.y + 52.0, r.end.y - 52.0))
	if p.distance_to(portal) < 115.0:
		p.x -= 160.0
	_foods.append({
		"data": chosen,
		"pos": p,
		"age": 0.0,
		"bob_seed": randf() * TAU,
	})


func _process(delta: float) -> void:
	if not active:
		return
	_time += delta
	_frenzy_timer = maxf(0.0, _frenzy_timer - delta)
	_hit_grace = maxf(0.0, _hit_grace - delta)

	var vp_mouse := get_viewport().get_mouse_position()
	var r := _arena_rect()
	_cursor_pos = Vector2(clampf(vp_mouse.x, r.position.x + 16.0, r.end.x - 16.0), clampf(vp_mouse.y, r.position.y + 16.0, r.end.y - 16.0))

	_update_rats(delta, r)
	_update_foods(delta)
	_update_hazards(delta)
	_update_portal(delta)
	_update_fx(delta)
	queue_redraw()


func _update_rats(delta: float, r: Rect2) -> void:
	if _rats.is_empty():
		return
	var speed_mult: float = 1.0 + (0.25 if RatData.has_relic("feast_belly") else 0.0) + (0.42 if _frenzy_timer > 0.0 else 0.0)
	var alpha: Dictionary = _rats[0]
	var a_pos: Vector2 = alpha["pos"]
	var to_cursor := _cursor_pos - a_pos
	var dist_c: float = to_cursor.length()
	var max_spd: float = 340.0 * speed_mult
	var desired_v := Vector2.ZERO
	if dist_c > 6.0:
		desired_v = to_cursor.normalized() * minf(max_spd, dist_c * 7.5)
	var a_vel: Vector2 = (alpha["vel"] as Vector2).lerp(desired_v, clampf(delta * 11.0, 0.0, 1.0))
	a_pos += a_vel * delta
	a_pos.x = clampf(a_pos.x, r.position.x + 16.0, r.end.x - 16.0)
	a_pos.y = clampf(a_pos.y, r.position.y + 16.0, r.end.y - 16.0)
	alpha["pos"] = a_pos
	alpha["vel"] = a_vel
	if a_vel.length() > 12.0:
		alpha["angle"] = lerp_angle(float(alpha["angle"]), a_vel.angle(), clampf(delta * 14.0, 0.0, 1.0))
	alpha["tail_wiggle"] = float(alpha["tail_wiggle"]) + delta * (8.0 + a_vel.length() * 0.045)

	# Follower boids swarm: seek Alpha Rat + cursor pull + clean neighbor separation!
	var count: int = _rats.size()
	var desired_orbit: float = 22.0 + sqrt(float(count)) * 10.5
	for i in range(1, count):
		var rat: Dictionary = _rats[i]
		var pos: Vector2 = rat["pos"]
		var vel: Vector2 = rat["vel"]
		var seed_v: float = float(rat["seed"])

		# Target swirling slightly behind & around Alpha Rat
		var orbit_ang: float = seed_v + _time * 0.75
		var slot_target := a_pos + Vector2(cos(orbit_ang), sin(orbit_ang)) * (desired_orbit * (0.45 + fmod(seed_v * 1.7, 0.65)))
		var steer: Vector2 = (slot_target - pos) * 4.4

		# Sample a handful of neighbors for crisp O(N) separation (zero lag even at 100 rats!)
		var sep := Vector2.ZERO
		var checks: int = mini(7, count - 1)
		for k in range(1, checks + 1):
			var j: int = (i + k * 3) % count
			if j == i:
				continue
			var other_p: Vector2 = _rats[j]["pos"]
			var diff := pos - other_p
			var d2: float = diff.length_squared()
			if d2 > 0.1 and d2 < 680.0:
				sep += diff.normalized() * (26.0 - sqrt(d2)) * 9.5

		# Gentle attraction toward nearby food within sniffing radius!
		for f in _foods:
			var fp: Vector2 = f["pos"]
			var fd: float = pos.distance_to(fp)
			if fd < 86.0 and fd > 1.0:
				steer += (fp - pos).normalized() * 145.0
				break

		vel += (steer + sep) * delta
		var spd: float = vel.length()
		var f_max: float = 325.0 * speed_mult
		if spd > f_max:
			vel = vel * (f_max / spd)
		elif spd > 1.0:
			vel *= pow(0.35, delta)

		pos += vel * delta
		pos.x = clampf(pos.x, r.position.x + 14.0, r.end.x - 14.0)
		pos.y = clampf(pos.y, r.position.y + 14.0, r.end.y - 14.0)
		rat["pos"] = pos
		rat["vel"] = vel
		if vel.length() > 14.0:
			rat["angle"] = lerp_angle(float(rat["angle"]), vel.angle(), clampf(delta * 12.0, 0.0, 1.0))
		rat["tail_wiggle"] = float(rat["tail_wiggle"]) + delta * (7.0 + vel.length() * 0.04)


func _update_foods(delta: float) -> void:
	_food_spawn_timer -= delta
	if _food_spawn_timer <= 0.0 and _foods.size() < 11:
		_spawn_random_food()
		_food_spawn_timer = 1.45

	for i in range(_foods.size() - 1, -1, -1):
		var f: Dictionary = _foods[i]
		f["age"] = float(f["age"]) + delta
		var fp: Vector2 = f["pos"]
		var eaten: bool = false
		# Check Alpha Rat + sampled swarm vanguard eating the food!
		var eat_checks: int = mini(_rats.size(), 18)
		for ri in range(eat_checks):
			var rp: Vector2 = _rats[ri]["pos"]
			if rp.distance_to(fp) <= (30.0 if ri == 0 else 22.0):
				eaten = true
				break
		if eaten:
			_consume_food(f)
			_foods.remove_at(i)


func _consume_food(f: Dictionary) -> void:
	var fd: Dictionary = f["data"]
	var fp: Vector2 = f["pos"]
	var variant: String = str(fd.get("variant", "normal"))
	var gained: int = RatData.record_food_eaten(fd)

	# Spawn new Rat Friends right out of the crumbs!
	for _k in range(gained):
		var off := Vector2(randf_range(-20.0, 20.0), randf_range(-20.0, 20.0))
		_spawn_rat(fp + off, variant)

	# Chili gives a juicy Swarm Frenzy speed burst!
	if str(fd["id"]) == "chili":
		_frenzy_timer = 4.5

	# Audio + Crumbs + Callout!
	AudioEngine.play("chomp", randf_range(0.92, 1.12), -5.0)
	AudioEngine.play("squeak", randf_range(0.88, 1.24), -7.0)
	if variant != "normal":
		AudioEngine.play("rare_eat", 1.0, -5.0)

	var col: Color = fd["color"]
	for _p in range(12):
		var ang: float = randf() * TAU
		var spd: float = randf_range(55.0, 175.0)
		_particles.append({
			"pos": fp,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"radius": randf_range(3.5, 7.0),
			"color": col,
			"age": 0.0,
			"life": randf_range(0.32, 0.62),
		})

	var tag := "+%d RATS!" % gained if gained > 1 else "+1 RAT!"
	if variant != "normal":
		tag += " (%s)" % variant.to_upper()
	_popups.append({
		"pos": fp + Vector2(-70.0, -24.0),
		"text": tag,
		"color": col,
		"age": 0.0,
		"life": 1.15,
	})

	var lvl: Dictionary = RatData.get_level()
	if not _portal_unlocked_announced and RatData.swarm_size >= int(lvl["min_swarm"]):
		_portal_unlocked_announced = true
		AudioEngine.play("boss_gong", 1.0, -3.5)
		_popups.append({
			"pos": _portal_pos() + Vector2(-130.0, -76.0),
			"text": "BOSS PORTAL OPEN! ENTER OR KEEP GROWING!",
			"color": Color(1.0, 0.90, 0.28),
			"age": 0.0,
			"life": 2.4,
		})

	swarm_updated.emit()


func _update_hazards(delta: float) -> void:
	# 1. Spring Mouse Traps
	for t in _traps:
		if not bool(t["armed"]):
			t["reset_timer"] = float(t["reset_timer"]) - delta
			if float(t["reset_timer"]) <= 0.0:
				t["armed"] = true
			continue
		if _hit_grace > 0.0:
			continue
		var tp: Vector2 = t["pos"]
		var hit_idx: int = -1
		for ri in range(_rats.size()):
			if (_rats[ri]["pos"] as Vector2).distance_to(tp) < 20.0:
				hit_idx = ri
				break
		if hit_idx >= 0:
			t["armed"] = false
			t["reset_timer"] = 5.5
			_hit_grace = 0.75
			AudioEngine.play("trap_snap", randf_range(0.95, 1.08), -3.0)
			if RatData.swarm_size > 1:
				var lost: int = mini(2, RatData.swarm_size - 1)
				RatData.lose_rats(lost)
				for _k in range(lost):
					if _rats.size() > 1:
						_rats.pop_back()
				_popups.append({
					"pos": tp + Vector2(-70.0, -28.0),
					"text": "SNAP TRAP! -%d RAT!" % lost,
					"color": Color(1.0, 0.34, 0.34),
					"age": 0.0,
					"life": 1.1,
				})
				swarm_updated.emit()

	# 2. Patrolling Sweeper / Cat Paw Shadows
	for pat in _patrols:
		pat["phase"] = float(pat["phase"]) + delta * float(pat["speed"])
		var frac: float = 0.5 + 0.5 * sin(float(pat["phase"]))
		var pp: Vector2 = (pat["a"] as Vector2).lerp(pat["b"] as Vector2, frac)
		pat["pos"] = pp
		if _hit_grace > 0.0 or RatData.swarm_size <= 1:
			continue
		var rad: float = float(pat["radius"])
		var alpha_p: Vector2 = _rats[0]["pos"]
		if alpha_p.distance_to(pp) < rad:
			_hit_grace = 0.85
			AudioEngine.play("trap_snap", 0.72, -5.0)
			RatData.lose_rats(1)
			if _rats.size() > 1:
				_rats.pop_back()
			_popups.append({
				"pos": pp + Vector2(-65.0, -34.0),
				"text": "SWATTED! -1 RAT!",
				"color": Color(1.0, 0.36, 0.42),
				"age": 0.0,
				"life": 1.0,
			})
			swarm_updated.emit()


func _update_portal(delta: float) -> void:
	var lvl: Dictionary = RatData.get_level()
	if RatData.swarm_size < int(lvl["min_swarm"]) or _rats.is_empty():
		_portal_enter_charge = 0.0
		return
	var alpha_p: Vector2 = _rats[0]["pos"]
	if alpha_p.distance_to(_portal_pos()) <= 58.0:
		_portal_enter_charge += delta * 1.15
		if _portal_enter_charge >= 1.0:
			_portal_enter_charge = 0.0
			boss_portal_entered.emit()
	else:
		_portal_enter_charge = maxf(0.0, _portal_enter_charge - delta * 1.8)


func _update_fx(delta: float) -> void:
	for i in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) >= float(p["life"]):
			_particles.remove_at(i)
			continue
		p["pos"] = p["pos"] + p["vel"] * delta
		p["vel"] = p["vel"] * pow(0.25, delta)

	for i in range(_popups.size() - 1, -1, -1):
		var pop: Dictionary = _popups[i]
		pop["age"] = float(pop["age"]) + delta
		if float(pop["age"]) >= float(pop["life"]):
			_popups.remove_at(i)
			continue
		pop["pos"] = pop["pos"] + Vector2(0.0, -36.0) * delta


func _draw() -> void:
	if not active:
		return
	var r := _arena_rect()
	var lvl: Dictionary = RatData.get_level()
	var glow_c: Color = lvl.get("col_glow", Color(1.0, 0.78, 0.25))
	var font: Font = ThemeDB.fallback_font

	# Ornate gothic arena border
	draw_rect(r, Color(glow_c.r, glow_c.g, glow_c.b, 0.42), false, 3.0)
	draw_rect(r.grow(-5.0), Color(glow_c.r, glow_c.g, glow_c.b, 0.16), false, 1.2)

	# Boss Challenge Portal Altar on right side of arena!
	_draw_boss_portal(lvl, font)

	# Spring Mouse Traps
	for t in _traps:
		_draw_trap(t)

	# Patrolling Cat Paw / Broom Danger Shadows
	for pat in _patrols:
		var pp: Vector2 = pat["pos"]
		var rad: float = float(pat["radius"])
		var pulse: float = 0.8 + 0.2 * sin(_time * 8.0)
		draw_circle(pp, rad, Color(0.88, 0.12, 0.18, 0.24 * pulse))
		draw_arc(pp, rad, 0.0, TAU, 28, Color(1.0, 0.28, 0.28, 0.82), 2.5, true)
		# Stylized shadow paw pads inside circle
		draw_circle(pp + Vector2(0.0, 6.0), rad * 0.34, Color(0.08, 0.02, 0.06, 0.65))
		for toe in [-0.7, -0.25, 0.25, 0.7]:
			draw_circle(pp + Vector2(sin(float(toe)) * rad * 0.48, -rad * 0.32 + absf(float(toe)) * 6.0), rad * 0.16, Color(0.08, 0.02, 0.06, 0.65))

	# All 6 Food Items with glowing aroma rings!
	for f in _foods:
		_draw_food(f)

	# Glowing Cheese Sigil Cursor Beacon
	var cur_r: float = 12.0 + sin(_time * 6.0) * 2.5
	draw_arc(_cursor_pos, cur_r, 0.0, TAU, 24, Color(1.0, 0.88, 0.28, 0.78), 2.0, true)
	draw_circle(_cursor_pos, 3.5, Color(1.0, 0.94, 0.45, 0.9))

	# Draw Follower Rats first, then Crowned Alpha Rat on top!
	for i in range(_rats.size() - 1, -1, -1):
		_draw_rat(_rats[i], i == 0)

	# Crumb particles
	for p in _particles:
		var prog: float = clampf(float(p["age"]) / maxf(float(p["life"]), 0.01), 0.0, 1.0)
		var c: Color = p["color"]
		c.a = 1.0 - prog
		draw_circle(p["pos"], float(p["radius"]) * (1.0 - prog * 0.5), c)

	# Floating popups
	if font:
		for pop in _popups:
			var prog: float = clampf(float(pop["age"]) / maxf(float(pop["life"]), 0.01), 0.0, 1.0)
			var c: Color = pop["color"]
			c.a = 1.0 - prog * prog
			draw_string(font, pop["pos"] + Vector2(1.5, 1.5), str(pop["text"]), HORIZONTAL_ALIGNMENT_CENTER, 240.0, 15, Color(0.0, 0.0, 0.0, c.a * 0.85))
			draw_string(font, pop["pos"], str(pop["text"]), HORIZONTAL_ALIGNMENT_CENTER, 240.0, 15, c)


func _draw_boss_portal(lvl: Dictionary, font: Font) -> void:
	var p := _portal_pos()
	var min_sw: int = int(lvl["min_swarm"])
	var ready: bool = RatData.swarm_size >= min_sw
	var rad: float = 54.0

	if ready:
		var pulse: float = 0.85 + 0.15 * sin(_time * 4.5)
		draw_circle(p, rad * 1.32, Color(1.0, 0.82, 0.22, 0.18 * pulse))
		draw_circle(p, rad, Color(0.16, 0.06, 0.26, 0.92))
		# Rotating runic circle
		draw_arc(p, rad, _time * 1.4, _time * 1.4 + TAU * 0.78, 32, Color(1.0, 0.88, 0.28), 4.0, true)
		draw_arc(p, rad * 0.74, -_time * 2.0, -_time * 2.0 + TAU * 0.7, 24, Color(0.98, 0.34, 0.62), 3.0, true)
		if _portal_enter_charge > 0.01:
			draw_arc(p, rad + 9.0, -PI * 0.5, -PI * 0.5 + TAU * _portal_enter_charge, 32, Color(0.36, 1.0, 0.68), 5.5, true)
		if font:
			draw_string(font, p + Vector2(-72.0, -6.0), "BOSS GATE", HORIZONTAL_ALIGNMENT_CENTER, 144.0, 14, Color(1.0, 0.92, 0.34))
			draw_string(font, p + Vector2(-72.0, 14.0), "ENTER TO DUEL!", HORIZONTAL_ALIGNMENT_CENTER, 144.0, 11, Color(0.42, 1.0, 0.74))
	else:
		draw_circle(p, rad, Color(0.10, 0.08, 0.14, 0.82))
		draw_arc(p, rad, 0.0, TAU, 28, Color(0.45, 0.40, 0.52), 2.5, true)
		if font:
			draw_string(font, p + Vector2(-72.0, -6.0), "BOSS SEALED", HORIZONTAL_ALIGNMENT_CENTER, 144.0, 13, Color(0.66, 0.62, 0.74))
			draw_string(font, p + Vector2(-72.0, 14.0), "NEED %d RATS" % min_sw, HORIZONTAL_ALIGNMENT_CENTER, 144.0, 12, Color(1.0, 0.64, 0.34))


func _draw_trap(t: Dictionary) -> void:
	var p: Vector2 = t["pos"]
	var armed: bool = bool(t["armed"])
	var col_wood := Color(0.54, 0.36, 0.20) if armed else Color(0.32, 0.24, 0.18, 0.55)
	var rect := Rect2(p - Vector2(18.0, 11.0), Vector2(36.0, 22.0))
	draw_rect(rect, col_wood, true)
	draw_rect(rect, Color(0.85, 0.32, 0.24, 0.85) if armed else Color(0.45, 0.45, 0.50, 0.45), false, 2.0)
	# Metallic spring bar
	if armed:
		draw_rect(Rect2(p - Vector2(14.0, 8.0), Vector2(12.0, 16.0)), Color(0.75, 0.78, 0.84), false, 2.2)
		draw_circle(p + Vector2(9.0, 0.0), 4.0, Color(1.0, 0.82, 0.22)) # Bait crumb!
	else:
		draw_line(p + Vector2(-14.0, -7.0), p + Vector2(14.0, 7.0), Color(0.65, 0.68, 0.74, 0.6), 2.5)


func _draw_food(f: Dictionary) -> void:
	var fd: Dictionary = f["data"]
	var fid: String = str(fd["id"])
	var p: Vector2 = f["pos"] + Vector2(0.0, sin(_time * 3.5 + float(f["bob_seed"])) * 3.0)
	var col: Color = fd["color"]
	var acc: Color = fd["accent"]

	# Glowing aroma ring!
	var glow_r: float = 20.0 + sin(_time * 4.5 + float(f["bob_seed"])) * 3.5
	draw_circle(p, glow_r, Color(col.r, col.g, col.b, 0.18))
	if str(fd["variant"]) != "normal":
		draw_arc(p, glow_r, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.65), 1.8, true)

	match fid:
		"cheddar":
			var poly := PackedVector2Array([p + Vector2(-13.0, 8.0), p + Vector2(14.0, 6.0), p + Vector2(2.0, -12.0)])
			draw_colored_polygon(poly, col)
			draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[0]]), acc, 1.8, true)
			draw_circle(p + Vector2(-2.0, 2.0), 2.6, acc)
			draw_circle(p + Vector2(5.0, 2.5), 2.0, acc)
		"pizza":
			var slice := PackedVector2Array([p + Vector2(-12.0, -10.0), p + Vector2(12.0, -10.0), p + Vector2(0.0, 15.0)])
			draw_colored_polygon(slice, col)
			draw_line(p + Vector2(-13.0, -10.0), p + Vector2(13.0, -10.0), Color(0.76, 0.48, 0.18), 5.0)
			draw_circle(p + Vector2(-3.0, -3.0), 3.0, acc)
			draw_circle(p + Vector2(4.0, -2.0), 2.8, acc)
			draw_circle(p + Vector2(0.0, 5.0), 2.6, acc)
		"roquefort":
			var wedge := PackedVector2Array([p + Vector2(-14.0, 9.0), p + Vector2(14.0, 7.0), p + Vector2(4.0, -12.0)])
			draw_colored_polygon(wedge, Color(0.84, 0.96, 0.86))
			draw_circle(p + Vector2(-3.0, 2.0), 3.4, acc)
			draw_circle(p + Vector2(5.0, 1.0), 2.8, col)
			draw_circle(p + Vector2(1.0, -5.0), 2.4, acc)
		"chili":
			draw_arc(p + Vector2(4.0, -2.0), 12.0, 0.6, 2.9, 14, col, 6.5, true)
			draw_circle(p + Vector2(-6.0, -8.0), 3.0, Color(0.28, 0.82, 0.34))
			draw_circle(p + Vector2(9.0, 8.0), 3.0, acc)
		"grapes":
			var offsets := [Vector2(-5, -5), Vector2(4, -5), Vector2(-8, 2), Vector2(0, 2), Vector2(8, 2), Vector2(-4, 9), Vector2(4, 9)]
			for o in offsets:
				draw_circle(p + o, 5.2, col)
				draw_circle(p + o + Vector2(-1.5, -1.5), 1.8, acc)
		"golden_wheel":
			draw_circle(p, 15.0, col)
			draw_arc(p, 15.0, 0.0, TAU, 24, acc, 2.6, true)
			draw_circle(p + Vector2(-4.0, -3.0), 3.0, Color(0.85, 0.62, 0.10))
			draw_circle(p + Vector2(5.0, 3.0), 2.5, Color(0.85, 0.62, 0.10))


func _draw_rat(rat: Dictionary, is_alpha: bool) -> void:
	var p: Vector2 = rat["pos"]
	var ang: float = float(rat["angle"])
	var s: float = float(rat["size"])
	var variant: String = str(rat["variant"])
	var wig: float = float(rat["tail_wiggle"])
	var fwd := Vector2(cos(ang), sin(ang))
	var right := Vector2(-sin(ang), cos(ang))

	# Distinct body & eye colors by recruited food variant!
	var body_col := Color(0.52, 0.48, 0.54)
	var ear_col := Color(0.86, 0.56, 0.62)
	var eye_col := Color(1.0, 0.90, 0.30) if is_alpha else Color(0.95, 0.25, 0.32)
	match variant:
		"alpha":
			body_col = Color(0.82, 0.78, 0.86)
			eye_col = Color(1.0, 0.92, 0.28)
		"plague":
			body_col = Color(0.36, 0.56, 0.42)
			eye_col = Color(0.45, 1.0, 0.55)
		"fury":
			body_col = Color(0.62, 0.32, 0.30)
			eye_col = Color(1.0, 0.55, 0.18)
		"oracle":
			body_col = Color(0.50, 0.38, 0.68)
			eye_col = Color(0.36, 0.95, 1.0)
		"crown":
			body_col = Color(0.92, 0.86, 0.72)
			eye_col = Color(1.0, 0.90, 0.28)

	# Swishing multi-segment pink tail!
	var tail_pts := PackedVector2Array()
	for k in range(5):
		var frac: float = float(k) / 4.0
		var sway: float = sin(wig - frac * 3.2) * (5.5 * frac * s)
		tail_pts.append(p - fwd * (8.0 + frac * 17.0) * s + right * sway)
	draw_polyline(tail_pts, Color(0.90, 0.56, 0.64), 2.5 * s, true)

	# Drop shadow + Plump oval rat body
	draw_circle(p + Vector2(0.0, 3.0), 8.5 * s, Color(0.0, 0.0, 0.0, 0.28))
	draw_circle(p - fwd * 2.5 * s, 7.2 * s, body_col)
	draw_circle(p + fwd * 4.5 * s, 5.6 * s, body_col.lightened(0.08))

	# Round ears
	draw_circle(p + fwd * 3.0 * s + right * 5.2 * s, 3.4 * s, body_col.darkened(0.12))
	draw_circle(p + fwd * 3.0 * s - right * 5.2 * s, 3.4 * s, body_col.darkened(0.12))
	draw_circle(p + fwd * 3.2 * s + right * 5.2 * s, 1.9 * s, ear_col)
	draw_circle(p + fwd * 3.2 * s - right * 5.2 * s, 1.9 * s, ear_col)

	# Pointed snout + pink nose + glowing eyes!
	draw_circle(p + fwd * 10.0 * s, 2.2 * s, ear_col)
	draw_circle(p + fwd * 6.8 * s + right * 2.4 * s, 1.7 * s, eye_col)
	draw_circle(p + fwd * 6.8 * s - right * 2.4 * s, 1.7 * s, eye_col)

	# Crowned Alpha Rat / Crown Acolyte glowing golden halo!
	if is_alpha or variant == "crown":
		var tier: int = int(RatData.get_swarm_tier()["tier"])
		var halo_r: float = (13.0 + float(tier) * 2.0) * s if is_alpha else 9.0 * s
		draw_arc(p, halo_r, 0.0, TAU, 20, Color(1.0, 0.88, 0.26, 0.85 if is_alpha else 0.55), 2.2 if is_alpha else 1.4, true)
