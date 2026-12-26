extends Node2D
class_name CloudSim

## 2D Cloud Physics & Visual FX Simulator for all 8 Vape Tricks!
## Handles volumetric layered puffs, perspective O-Rings, interactive Ghost Inhale orbs,
## morphing Jellyfish, 4-jet Dragon Exhales, Bane Waterfalls, interactive Mouse-Whipped Tornados,
## Bull's Rings, Imperial Nova Prism Shockwaves, confetti, camera flashbulbs, and score popups.

signal ghost_resolved(perfect: bool, quality: float)
signal tornado_boosted(power_ratio: float)

var _time: float = 0.0
var _puffs: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _jellyfish: Array[Dictionary] = []
var _shockwaves: Array[Dictionary] = []
var _confetti: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _popups: Array[Dictionary] = []

# Interactive Ghost Inhale state
var active_ghost: Dictionary = {} # active: bool, pos, mouth_pos, age, sweet_start, sweet_end, max_age, color, rainbow

# Interactive Tornado Whip state
var active_tornado: Dictionary = {} # active: bool, pos, age, life, height, spin, whip_energy, bonus_awarded, color, rainbow


func clear_all() -> void:
	_puffs.clear()
	_rings.clear()
	_jellyfish.clear()
	_shockwaves.clear()
	_confetti.clear()
	_flashes.clear()
	_popups.clear()
	active_ghost = {}
	active_tornado = {}
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_update_puffs(delta)
	_update_rings(delta)
	_update_jellyfish(delta)
	_update_ghost(delta)
	_update_tornado(delta)
	_update_shockwaves(delta)
	_update_confetti(delta)
	_update_flashes(delta)
	_update_popups(delta)
	queue_redraw()


func _get_cloud_color(stats: Dictionary, offset: float = 0.0) -> Color:
	if bool(stats.get("is_rainbow", false)):
		return VapeData.get_rainbow_color(_time * 0.35 + offset, 0.55, 1.0)
	var base_c: Color = stats.get("juice_color", Color(0.82, 0.96, 1.0))
	var accent_c: Color = stats.get("juice_accent", Color(0.35, 0.90, 1.0))
	return base_c.lerp(accent_c, 0.15 + 0.15 * sin(_time * 2.5 + offset * 6.0))


func spawn_ambient_ring(origin: Vector2, stats: Dictionary) -> void:
	var col := _get_cloud_color(stats, randf())
	_rings.append({
		"pos": origin,
		"vel": Vector2(randf_range(95.0, 155.0), randf_range(-42.0, -14.0)),
		"radius": randf_range(16.0, 22.0),
		"grow": 28.0,
		"thickness": 9.0,
		"age": 0.0,
		"life": 2.4,
		"color": col,
		"rainbow": bool(stats.get("is_rainbow", false)),
		"wobble_seed": randf() * TAU,
		"tilt": 0.42,
		"gold_shine": false,
	})


func spawn_o_ring(mouth_pos: Vector2, stats: Dictionary, charge: float, chain_idx: int) -> void:
	var cloud_scale: float = lerpf(0.85, 1.55, float(stats.get("cloud_power", 25.0)) / 100.0) * lerpf(0.75, 1.25, charge)
	var col := _get_cloud_color(stats, float(chain_idx) * 0.16)
	var speed: float = lerpf(210.0, 320.0, clampf(float(stats.get("precision", 25.0)) / 100.0, 0.0, 1.0))
	_rings.append({
		"pos": mouth_pos + Vector2(22.0, -4.0),
		"vel": Vector2(speed, randf_range(-28.0, -6.0) - float(chain_idx) * 4.0),
		"radius": 22.0 * cloud_scale,
		"grow": 44.0 * cloud_scale,
		"thickness": 13.0 * cloud_scale,
		"age": 0.0,
		"life": 2.35,
		"color": col,
		"rainbow": bool(stats.get("is_rainbow", false)),
		"wobble_seed": randf() * TAU,
		"tilt": 0.44,
		"gold_shine": chain_idx >= 3,
	})
	# Accompanying tiny rim puffs
	for _i in range(6):
		_spawn_puff(
			mouth_pos + Vector2(18.0, randf_range(-10.0, 10.0)),
			Vector2(randf_range(60.0, 130.0), randf_range(-45.0, 25.0)),
			randf_range(12.0, 20.0) * cloud_scale,
			28.0,
			randf_range(0.65, 1.15),
			col,
			bool(stats.get("is_rainbow", false))
		)


func spawn_ghost_orb(mouth_pos: Vector2, stats: Dictionary, charge: float) -> void:
	var prec: float = float(stats.get("precision", 25.0)) / 100.0
	var sweet_width: float = lerpf(0.32, 0.50, prec)
	var col := _get_cloud_color(stats, 0.2)
	active_ghost = {
		"active": true,
		"snapped": false,
		"mouth_pos": mouth_pos,
		"pos": mouth_pos + Vector2(78.0, -10.0),
		"radius": 24.0 * lerpf(0.9, 1.35, charge),
		"age": 0.0,
		"sweet_start": 0.42,
		"sweet_end": 0.42 + sweet_width,
		"max_age": 1.35,
		"color": col,
		"rainbow": bool(stats.get("is_rainbow", false)),
	}
	for _i in range(10):
		_spawn_puff(
			mouth_pos + Vector2(45.0, randf_range(-14.0, 14.0)),
			Vector2(randf_range(40.0, 95.0), randf_range(-25.0, 25.0)),
			randf_range(14.0, 22.0),
			22.0,
			0.85,
			col,
			bool(stats.get("is_rainbow", false))
		)


func try_snap_ghost() -> bool:
	if not bool(active_ghost.get("active", false)):
		return false
	var age: float = float(active_ghost["age"])
	var s0: float = float(active_ghost["sweet_start"])
	var s1: float = float(active_ghost["sweet_end"])
	var perfect: bool = (age >= s0 and age <= s1)
	var center: float = (s0 + s1) * 0.5
	var quality: float = clampf(1.0 - absf(age - center) / maxf((s1 - s0) * 0.9, 0.1), 0.25, 1.0)
	if not perfect:
		quality *= 0.55

	# Suction streaks zooming back to mouth!
	var pos: Vector2 = active_ghost["pos"]
	var mouth: Vector2 = active_ghost["mouth_pos"]
	var col: Color = active_ghost["color"]
	var rb: bool = bool(active_ghost["rainbow"])
	for _i in range(14):
		var start_p := pos + Vector2(randf_range(-34.0, 34.0), randf_range(-34.0, 34.0))
		var to_mouth := (mouth - start_p) * 3.4
		_spawn_puff(start_p, to_mouth, randf_range(12.0, 20.0), -18.0, 0.34, col, rb)

	if perfect:
		_shockwaves.append({
			"pos": mouth + Vector2(18.0, -4.0),
			"radius": 12.0,
			"max_radius": 115.0,
			"age": 0.0,
			"life": 0.42,
			"color": Color(1.0, 0.90, 0.30),
			"width": 5.0,
		})

	active_ghost["active"] = false
	ghost_resolved.emit(perfect, quality)
	return true


func spawn_jellyfish(mouth_pos: Vector2, stats: Dictionary, charge: float) -> void:
	var cloud_scale: float = lerpf(0.95, 1.60, float(stats.get("cloud_power", 25.0)) / 100.0) * lerpf(0.85, 1.25, charge)
	var col := _get_cloud_color(stats, 0.35)
	var rb: bool = bool(stats.get("is_rainbow", false))
	# Big lead O-ring + luminous jellyfish head & trailing tentacles!
	_jellyfish.append({
		"pos": mouth_pos + Vector2(42.0, -8.0),
		"vel": Vector2(155.0, -34.0),
		"radius": 34.0 * cloud_scale,
		"age": 0.0,
		"life": 3.1,
		"color": col,
		"rainbow": rb,
		"seed": randf() * TAU,
	})
	for _i in range(14):
		_spawn_puff(
			mouth_pos + Vector2(randf_range(12.0, 55.0), randf_range(-16.0, 16.0)),
			Vector2(randf_range(95.0, 195.0), randf_range(-42.0, 12.0)),
			randf_range(16.0, 26.0) * cloud_scale,
			34.0,
			randf_range(0.9, 1.6),
			col,
			rb
		)


func spawn_dragon(mouth_pos: Vector2, nose_pos: Vector2, stats: Dictionary, charge: float) -> void:
	var cloud_scale: float = lerpf(0.95, 1.65, float(stats.get("cloud_power", 25.0)) / 100.0) * lerpf(0.85, 1.3, charge)
	var col := _get_cloud_color(stats, 0.5)
	var rb: bool = bool(stats.get("is_rainbow", false))
	# 4 roaring angled jets: 2 downward from nostrils, 2 wide outward from mouth corners!
	var jets := [
		{"orig": nose_pos + Vector2(-8.0, 4.0), "dir": Vector2(-0.55, 0.84)},
		{"orig": nose_pos + Vector2(14.0, 4.0), "dir": Vector2(0.58, 0.81)},
		{"orig": mouth_pos + Vector2(-18.0, 0.0), "dir": Vector2(-0.92, -0.35)},
		{"orig": mouth_pos + Vector2(22.0, 0.0), "dir": Vector2(0.95, -0.25)},
	]
	for jet in jets:
		var orig: Vector2 = jet["orig"]
		var dir: Vector2 = jet["dir"]
		for k in range(11):
			var spd: float = randf_range(175.0, 390.0) * cloud_scale
			var spread: Vector2 = dir.rotated(randf_range(-0.18, 0.18))
			_spawn_puff(
				orig + spread * float(k) * 5.0,
				spread * spd,
				randf_range(14.0, 26.0) * cloud_scale,
				52.0 * cloud_scale,
				randf_range(0.85, 1.55),
				col.lerp(Color(1.0, 0.65, 0.30), 0.22),
				rb
			)
	_shockwaves.append({
		"pos": mouth_pos,
		"radius": 18.0,
		"max_radius": 155.0 * cloud_scale,
		"age": 0.0,
		"life": 0.45,
		"color": Color(1.0, 0.56, 0.24),
		"width": 5.5,
	})


func spawn_bane_waterfall(mouth_pos: Vector2, nose_pos: Vector2, stats: Dictionary, charge: float) -> void:
	var cloud_scale: float = lerpf(0.90, 1.50, float(stats.get("cloud_power", 25.0)) / 100.0) * lerpf(0.8, 1.25, charge)
	var col := _get_cloud_color(stats, 0.7)
	var rb: bool = bool(stats.get("is_rainbow", false))
	# Thick sheet rising smoothly from chin/mouth straight up into nose & billowing over forehead!
	for i in range(26):
		var spread_x: float = randf_range(-28.0, 28.0)
		var start_p := mouth_pos + Vector2(spread_x, randf_range(6.0, 20.0))
		var to_nose := (nose_pos - start_p).normalized()
		var vel := to_nose * randf_range(85.0, 175.0) + Vector2(spread_x * 0.6, -55.0)
		_spawn_puff(
			start_p,
			vel,
			randf_range(14.0, 24.0) * cloud_scale,
			28.0,
			randf_range(0.95, 1.65),
			col,
			rb
		)


func spawn_tornado(table_pos: Vector2, stats: Dictionary, charge: float) -> void:
	var cloud_scale: float = lerpf(0.95, 1.55, float(stats.get("cloud_power", 25.0)) / 100.0) * lerpf(0.85, 1.25, charge)
	var col := _get_cloud_color(stats, 0.15)
	var rb: bool = bool(stats.get("is_rainbow", false))
	active_tornado = {
		"active": true,
		"pos": table_pos,
		"age": 0.0,
		"life": 2.45,
		"height": 90.0 * cloud_scale,
		"max_height": 270.0 * cloud_scale,
		"spin": 0.0,
		"whip_energy": 0.15,
		"bonus_awarded": false,
		"color": col,
		"rainbow": rb,
	}
	# Thick pooling cloud carpet across judge table / floor
	for i in range(22):
		var ox: float = randf_range(-130.0, 130.0)
		_spawn_puff(
			table_pos + Vector2(ox, randf_range(-12.0, 14.0)),
			Vector2(-ox * 0.35, randf_range(-22.0, 5.0)),
			randf_range(20.0, 34.0) * cloud_scale,
			26.0,
			randf_range(1.4, 2.2),
			col,
			rb
		)


func whip_tornado(strength: float) -> void:
	if not bool(active_tornado.get("active", false)):
		return
	var prev_e: float = float(active_tornado["whip_energy"])
	var next_e: float = clampf(prev_e + strength, 0.0, 1.0)
	active_tornado["whip_energy"] = next_e
	if next_e >= 0.78 and not bool(active_tornado.get("bonus_awarded", false)):
		active_tornado["bonus_awarded"] = true
		tornado_boosted.emit(next_e)
		_shockwaves.append({
			"pos": active_tornado["pos"] + Vector2(0.0, -110.0),
			"radius": 20.0,
			"max_radius": 165.0,
			"age": 0.0,
			"life": 0.45,
			"color": Color(1.0, 0.88, 0.25),
			"width": 5.5,
		})


func spawn_bulls_ring(nose_pos: Vector2, stats: Dictionary, charge: float) -> void:
	var cloud_scale: float = lerpf(0.9, 1.45, float(stats.get("cloud_power", 25.0)) / 100.0) * lerpf(0.85, 1.2, charge)
	var col := _get_cloud_color(stats, 0.82)
	var rb: bool = bool(stats.get("is_rainbow", false))
	_rings.append({
		"pos": nose_pos + Vector2(24.0, 10.0),
		"vel": Vector2(115.0, -12.0),
		"radius": 24.0 * cloud_scale,
		"grow": 26.0 * cloud_scale,
		"thickness": 14.0 * cloud_scale,
		"age": 0.0,
		"life": 2.1,
		"color": col.lerp(Color(1.0, 0.86, 0.35), 0.35),
		"rainbow": rb,
		"wobble_seed": randf() * TAU,
		"tilt": 0.72,
		"gold_shine": true,
	})
	for _i in range(10):
		_spawn_puff(
			nose_pos + Vector2(randf_range(-10.0, 26.0), randf_range(0.0, 18.0)),
			Vector2(randf_range(35.0, 110.0), randf_range(-40.0, 10.0)),
			randf_range(12.0, 20.0) * cloud_scale,
			24.0,
			1.0,
			col,
			rb
		)


func spawn_imperial_nova(center: Vector2, viewport_size: Vector2, stats: Dictionary) -> void:
	# Colossal signature triple-ring prism shockwave + imperial cloud explosion + stadium confetti!
	for r_idx in range(3):
		var c := VapeData.get_rainbow_color(float(r_idx) * 0.28 + _time * 0.2, 0.85, 1.0)
		_shockwaves.append({
			"pos": center,
			"radius": 20.0 + float(r_idx) * 28.0,
			"max_radius": 440.0 + float(r_idx) * 90.0,
			"age": 0.0,
			"life": 0.95 + float(r_idx) * 0.18,
			"color": c,
			"width": 10.0 - float(r_idx) * 2.0,
		})
	# Giant radial ring volley
	for k in range(6):
		var ang: float = -0.85 + float(k) * 0.34
		var dir := Vector2(cos(ang), sin(ang))
		_rings.append({
			"pos": center + dir * 24.0,
			"vel": dir * randf_range(240.0, 340.0),
			"radius": 32.0,
			"grow": 62.0,
			"thickness": 18.0,
			"age": 0.0,
			"life": 2.8,
			"color": VapeData.get_rainbow_color(float(k) / 6.0, 0.72, 1.0),
			"rainbow": true,
			"wobble_seed": randf() * TAU,
			"tilt": 0.55,
			"gold_shine": true,
		})
	# Dense prismatic vapor blast
	for _i in range(44):
		var ang: float = randf() * TAU
		var spd: float = randf_range(110.0, 420.0)
		var c := VapeData.get_rainbow_color(randf(), 0.62, 1.0)
		_spawn_puff(
			center + Vector2(randf_range(-20.0, 20.0), randf_range(-20.0, 20.0)),
			Vector2(cos(ang), sin(ang)) * spd,
			randf_range(22.0, 40.0),
			56.0,
			randf_range(1.3, 2.3),
			c,
			true
		)
	spawn_confetti(viewport_size, 58)
	spawn_camera_flashes(viewport_size, 10)
	var _unused := stats


func spawn_cough_sputter(mouth_pos: Vector2) -> void:
	for _i in range(14):
		_spawn_puff(
			mouth_pos + Vector2(randf_range(-12.0, 24.0), randf_range(-10.0, 12.0)),
			Vector2(randf_range(40.0, 130.0), randf_range(-40.0, 40.0)),
			randf_range(12.0, 22.0),
			24.0,
			0.9,
			Color(0.50, 0.48, 0.45),
			false
		)


func spawn_confetti(viewport_size: Vector2, count: int = 36) -> void:
	for _i in range(count):
		_confetti.append({
			"pos": Vector2(randf_range(40.0, viewport_size.x - 40.0), randf_range(-40.0, viewport_size.y * 0.25)),
			"vel": Vector2(randf_range(-110.0, 110.0), randf_range(80.0, 220.0)),
			"rot": randf() * TAU,
			"vrot": randf_range(-8.0, 8.0),
			"size": Vector2(randf_range(7.0, 13.0), randf_range(4.0, 7.0)),
			"color": VapeData.get_rainbow_color(randf(), 0.9, 1.0),
			"age": 0.0,
			"life": randf_range(2.0, 3.4),
		})


func spawn_camera_flashes(viewport_size: Vector2, count: int = 6) -> void:
	for _i in range(count):
		_flashes.append({
			"pos": Vector2(randf_range(40.0, viewport_size.x - 40.0), randf_range(viewport_size.y * 0.56, viewport_size.y * 0.86)),
			"radius": randf_range(18.0, 36.0),
			"age": 0.0,
			"life": randf_range(0.18, 0.34),
		})


func add_popup(pos: Vector2, text: String, color: Color = Color(1.0, 0.92, 0.32), font_size: int = 24) -> void:
	_popups.append({
		"pos": pos,
		"vel": Vector2(randf_range(-18.0, 18.0), -72.0),
		"text": text,
		"color": color,
		"size": font_size,
		"age": 0.0,
		"life": 1.35,
	})


func _spawn_puff(pos: Vector2, vel: Vector2, radius: float, grow: float, life: float, color: Color, rainbow: bool) -> void:
	if _puffs.size() > 260:
		_puffs.pop_front()
	_puffs.append({
		"pos": pos,
		"vel": vel,
		"radius": radius,
		"grow": grow,
		"age": 0.0,
		"life": life,
		"color": color,
		"rainbow": rainbow,
		"seed": randf() * TAU,
	})


func _update_puffs(delta: float) -> void:
	for i in range(_puffs.size() - 1, -1, -1):
		var p: Dictionary = _puffs[i]
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) >= float(p["life"]):
			_puffs.remove_at(i)
			continue
		var vel: Vector2 = p["vel"]
		vel *= pow(0.28, delta)
		vel.y -= 18.0 * delta
		vel.x += sin(_time * 3.0 + float(p["seed"])) * 24.0 * delta
		p["vel"] = vel
		p["pos"] = p["pos"] + vel * delta
		p["radius"] = maxf(4.0, float(p["radius"]) + float(p["grow"]) * delta)


func _update_rings(delta: float) -> void:
	for i in range(_rings.size() - 1, -1, -1):
		var r: Dictionary = _rings[i]
		r["age"] = float(r["age"]) + delta
		if float(r["age"]) >= float(r["life"]):
			_rings.remove_at(i)
			continue
		var vel: Vector2 = r["vel"]
		vel *= pow(0.52, delta)
		vel.y -= 10.0 * delta
		r["vel"] = vel
		r["pos"] = r["pos"] + vel * delta
		r["radius"] = float(r["radius"]) + float(r["grow"]) * delta
		r["grow"] = float(r["grow"]) * pow(0.65, delta)


func _update_jellyfish(delta: float) -> void:
	for i in range(_jellyfish.size() - 1, -1, -1):
		var j: Dictionary = _jellyfish[i]
		j["age"] = float(j["age"]) + delta
		if float(j["age"]) >= float(j["life"]):
			_jellyfish.remove_at(i)
			continue
		var vel: Vector2 = j["vel"]
		vel *= pow(0.55, delta)
		vel.y -= 26.0 * delta
		j["vel"] = vel
		j["pos"] = j["pos"] + vel * delta
		j["radius"] = float(j["radius"]) + 18.0 * delta


func _update_ghost(delta: float) -> void:
	if not bool(active_ghost.get("active", false)):
		return
	active_ghost["age"] = float(active_ghost["age"]) + delta
	var age: float = float(active_ghost["age"])
	var pos: Vector2 = active_ghost["pos"]
	pos.x += 28.0 * delta
	pos.y += sin(_time * 5.0) * 14.0 * delta
	active_ghost["pos"] = pos
	active_ghost["radius"] = float(active_ghost["radius"]) + 32.0 * delta
	if age >= float(active_ghost["max_age"]):
		active_ghost["active"] = false
		ghost_resolved.emit(false, 0.25)


func _update_tornado(delta: float) -> void:
	if not bool(active_tornado.get("active", false)):
		return
	active_tornado["age"] = float(active_tornado["age"]) + delta
	if float(active_tornado["age"]) >= float(active_tornado["life"]):
		active_tornado["active"] = false
		return
	var energy: float = float(active_tornado["whip_energy"])
	active_tornado["spin"] = float(active_tornado["spin"]) + delta * (7.0 + energy * 16.0)
	var target_h: float = lerpf(95.0, float(active_tornado["max_height"]), energy)
	active_tornado["height"] = lerpf(float(active_tornado["height"]), target_h, delta * 5.5)


func _update_shockwaves(delta: float) -> void:
	for i in range(_shockwaves.size() - 1, -1, -1):
		var sw: Dictionary = _shockwaves[i]
		sw["age"] = float(sw["age"]) + delta
		if float(sw["age"]) >= float(sw["life"]):
			_shockwaves.remove_at(i)


func _update_confetti(delta: float) -> void:
	for i in range(_confetti.size() - 1, -1, -1):
		var c: Dictionary = _confetti[i]
		c["age"] = float(c["age"]) + delta
		if float(c["age"]) >= float(c["life"]):
			_confetti.remove_at(i)
			continue
		var vel: Vector2 = c["vel"]
		vel.y += 140.0 * delta
		vel.x *= pow(0.7, delta)
		c["vel"] = vel
		c["pos"] = c["pos"] + vel * delta
		c["rot"] = float(c["rot"]) + float(c["vrot"]) * delta


func _update_flashes(delta: float) -> void:
	for i in range(_flashes.size() - 1, -1, -1):
		var fl: Dictionary = _flashes[i]
		fl["age"] = float(fl["age"]) + delta
		if float(fl["age"]) >= float(fl["life"]):
			_flashes.remove_at(i)


func _update_popups(delta: float) -> void:
	for i in range(_popups.size() - 1, -1, -1):
		var pop: Dictionary = _popups[i]
		pop["age"] = float(pop["age"]) + delta
		if float(pop["age"]) >= float(pop["life"]):
			_popups.remove_at(i)
			continue
		pop["pos"] = pop["pos"] + pop["vel"] * delta
		pop["vel"] = pop["vel"] * pow(0.35, delta)


func _draw() -> void:
	# 1. Camera flashbulbs in crowd
	for fl in _flashes:
		var p: float = float(fl["age"]) / maxf(float(fl["life"]), 0.01)
		var a: float = sin(p * PI) * 0.9
		var pos: Vector2 = fl["pos"]
		var rad: float = float(fl["radius"])
		draw_circle(pos, rad, Color(1.0, 0.98, 0.88, a * 0.35))
		draw_circle(pos, rad * 0.42, Color(1.0, 1.0, 1.0, a))

	# 2. Soft volumetric vapor puffs
	for p in _puffs:
		var prog: float = clampf(float(p["age"]) / maxf(float(p["life"]), 0.01), 0.0, 1.0)
		var alpha: float = sin(minf(prog * 3.8, 1.0) * PI * 0.5) * (1.0 - prog) * 0.54
		var col: Color = p["color"]
		if bool(p["rainbow"]):
			col = VapeData.get_rainbow_color(_time * 0.45 + float(p["seed"]) * 0.15, 0.52, 1.0)
		var pos: Vector2 = p["pos"]
		var rad: float = float(p["radius"])
		draw_circle(pos, rad * 1.38, Color(col.r, col.g, col.b, alpha * 0.28))
		draw_circle(pos, rad, Color(col.r, col.g, col.b, alpha * 0.68))
		draw_circle(pos + Vector2(-rad * 0.22, -rad * 0.22), rad * 0.55, Color(1.0, 1.0, 1.0, alpha * 0.36))

	# 3. Interactive Tornado Funnel
	if bool(active_tornado.get("active", false)):
		_draw_tornado()

	# 4. Perspective 3D-shaded O-Rings
	for r in _rings:
		_draw_o_ring(r)

	# 5. Glowing Vape Jellyfish
	for j in _jellyfish:
		_draw_jellyfish(j)

	# 6. Interactive Ghost Inhale Orb + Golden Snap Target!
	if bool(active_ghost.get("active", false)):
		_draw_ghost_orb()

	# 7. Shockwaves
	for sw in _shockwaves:
		var p: float = clampf(float(sw["age"]) / maxf(float(sw["life"]), 0.01), 0.0, 1.0)
		var rad: float = lerpf(float(sw["radius"]), float(sw["max_radius"]), 1.0 - pow(1.0 - p, 2.2))
		var col: Color = sw["color"]
		var alpha: float = (1.0 - p) * 0.85
		draw_arc(sw["pos"], rad, 0.0, TAU, 48, Color(col.r, col.g, col.b, alpha), float(sw["width"]) * (1.0 - p * 0.5), true)
		draw_arc(sw["pos"], rad * 0.94, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, alpha * 0.45), 2.0, true)

	# 8. Confetti
	for c in _confetti:
		var p: float = clampf(float(c["age"]) / maxf(float(c["life"]), 0.01), 0.0, 1.0)
		var col: Color = c["color"]
		col.a = 1.0 - maxf(0.0, (p - 0.7) / 0.3)
		var pos: Vector2 = c["pos"]
		var sz: Vector2 = c["size"]
		var rot: float = float(c["rot"])
		var dir := Vector2(cos(rot), sin(rot)) * sz.x * 0.5
		var perp := Vector2(-sin(rot), cos(rot)) * sz.y * 0.5
		var poly := PackedVector2Array([
			pos - dir - perp,
			pos + dir - perp,
			pos + dir + perp,
			pos - dir + perp,
		])
		draw_colored_polygon(poly, col)

	# 9. Floating Score Popups
	var font: Font = ThemeDB.fallback_font
	if font:
		for pop in _popups:
			var p: float = clampf(float(pop["age"]) / maxf(float(pop["life"]), 0.01), 0.0, 1.0)
			var alpha: float = 1.0 - pow(p, 2.2)
			var col: Color = pop["color"]
			col.a = alpha
			var shadow := Color(0.05, 0.02, 0.12, alpha * 0.9)
			var txt: String = str(pop["text"])
			var sz: int = int(pop["size"])
			var pos: Vector2 = pop["pos"]
			draw_string(font, pos + Vector2(2.0, 2.0), txt, HORIZONTAL_ALIGNMENT_CENTER, 320.0, sz, shadow)
			draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_CENTER, 320.0, sz, col)


func _draw_o_ring(r: Dictionary) -> void:
	var prog: float = clampf(float(r["age"]) / maxf(float(r["life"]), 0.01), 0.0, 1.0)
	var alpha: float = sin(minf(prog * 5.0, 1.0) * PI * 0.5) * (1.0 - prog * 0.85)
	var pos: Vector2 = r["pos"]
	var rad: float = float(r["radius"])
	var thick: float = float(r["thickness"]) * (1.0 + prog * 0.5)
	var tilt: float = float(r["tilt"])
	var seed_v: float = float(r["wobble_seed"])
	var col: Color = r["color"]
	if bool(r["rainbow"]):
		col = VapeData.get_rainbow_color(_time * 0.5 + seed_v * 0.2, 0.65, 1.0)

	var segs := 36
	var pts := PackedVector2Array()
	pts.resize(segs + 1)
	for i in range(segs + 1):
		var a: float = (float(i) / float(segs)) * TAU
		var wob: float = 1.0 + 0.07 * sin(a * 3.0 + _time * 5.0 + seed_v)
		pts[i] = pos + Vector2(cos(a) * rad * tilt * wob, sin(a) * rad * wob)

	# Outer soft halo + dense body + inner white specular highlight
	draw_polyline(pts, Color(col.r, col.g, col.b, alpha * 0.28), thick * 2.1, true)
	draw_polyline(pts, Color(col.r, col.g, col.b, alpha * 0.78), thick, true)
	draw_polyline(pts, Color(1.0, 1.0, 1.0, alpha * 0.58), thick * 0.36, true)

	if bool(r.get("gold_shine", false)):
		draw_polyline(pts, Color(1.0, 0.90, 0.32, alpha * 0.55), thick * 0.25, true)


func _draw_jellyfish(j: Dictionary) -> void:
	var prog: float = clampf(float(j["age"]) / maxf(float(j["life"]), 0.01), 0.0, 1.0)
	var alpha: float = sin(minf(prog * 4.5, 1.0) * PI * 0.5) * (1.0 - prog * 0.8)
	var pos: Vector2 = j["pos"]
	var rad: float = float(j["radius"])
	var seed_v: float = float(j["seed"])
	var col: Color = j["color"]
	if bool(j["rainbow"]):
		col = VapeData.get_rainbow_color(_time * 0.45 + seed_v, 0.68, 1.0)

	# Trailing wavy vapor tentacles
	for t_idx in range(-2, 3):
		var t_pts := PackedVector2Array()
		for k in range(10):
			var frac: float = float(k) / 9.0
			var tx: float = pos.x - frac * rad * 2.5 - 6.0
			var ty: float = pos.y + float(t_idx) * rad * 0.34 + sin(_time * 6.5 + frac * 5.5 + float(t_idx)) * (8.0 + frac * 14.0)
			t_pts.append(Vector2(tx, ty))
		draw_polyline(t_pts, Color(col.r, col.g, col.b, alpha * 0.42), 10.0 * (1.0 - absf(float(t_idx)) * 0.14), true)
		draw_polyline(t_pts, Color(1.0, 1.0, 1.0, alpha * 0.32), 3.2, true)

	# Translucent Jellyfish Bell (dome + glowing outer ring rim)
	var dome_pts := PackedVector2Array()
	for i in range(25):
		var a: float = -PI * 0.5 + (float(i) / 24.0) * PI
		var pulse: float = 1.0 + 0.09 * sin(_time * 7.0 + seed_v)
		dome_pts.append(pos + Vector2(cos(a) * rad * 1.15 * pulse, sin(a) * rad * 0.92 / pulse))
	draw_colored_polygon(dome_pts, Color(col.r, col.g, col.b, alpha * 0.52))
	draw_polyline(dome_pts, Color(1.0, 1.0, 1.0, alpha * 0.72), 4.5, true)

	# Glowing collar O-ring framing the bell
	var ring_pts := PackedVector2Array()
	for i in range(29):
		var a: float = (float(i) / 28.0) * TAU
		ring_pts.append(pos + Vector2(cos(a) * rad * 0.32, sin(a) * rad * 1.05))
	draw_polyline(ring_pts, Color(col.r, col.g, col.b, alpha * 0.75), 11.0, true)
	draw_polyline(ring_pts, Color(1.0, 1.0, 1.0, alpha * 0.6), 3.6, true)


func _draw_ghost_orb() -> void:
	var pos: Vector2 = active_ghost["pos"]
	var rad: float = float(active_ghost["radius"])
	var age: float = float(active_ghost["age"])
	var s0: float = float(active_ghost["sweet_start"])
	var s1: float = float(active_ghost["sweet_end"])
	var col: Color = active_ghost["color"]
	if bool(active_ghost["rainbow"]):
		col = VapeData.get_rainbow_color(_time * 0.6, 0.55, 1.0)
	var in_sweet: bool = (age >= s0 and age <= s1)

	# Floating dense Ghost Orb
	draw_circle(pos, rad * 1.35, Color(col.r, col.g, col.b, 0.30))
	draw_circle(pos, rad, Color(col.r, col.g, col.b, 0.78))
	draw_circle(pos + Vector2(-rad * 0.25, -rad * 0.25), rad * 0.5, Color(1.0, 1.0, 1.0, 0.65))

	# Timing Capture Ring: shrinks inward to meet the orb radius during sweet window!
	var target_r: float = rad * 1.12
	var progress: float = clampf(age / maxf(s1, 0.1), 0.0, 1.35)
	var cue_r: float = lerpf(target_r * 2.15, target_r * 0.78, progress)
	var cue_col := Color(1.0, 0.90, 0.22, 0.96) if in_sweet else Color(0.30, 0.95, 1.0, 0.75)
	draw_arc(pos, target_r, 0.0, TAU, 36, Color(1.0, 1.0, 1.0, 0.45), 2.5, true)
	draw_arc(pos, cue_r, 0.0, TAU, 36, cue_col, 5.5 if in_sweet else 3.2, true)

	var font: Font = ThemeDB.fallback_font
	if font:
		var lbl := "SNAP NOW! [SPACE]" if in_sweet else "WAIT..."
		draw_string(font, pos + Vector2(-80.0, -rad - 18.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 160.0, 16, cue_col)


func _draw_tornado() -> void:
	var base: Vector2 = active_tornado["pos"]
	var h: float = float(active_tornado["height"])
	var spin: float = float(active_tornado["spin"])
	var energy: float = float(active_tornado["whip_energy"])
	var prog: float = clampf(float(active_tornado["age"]) / maxf(float(active_tornado["life"]), 0.01), 0.0, 1.0)
	var alpha: float = sin(minf(prog * 5.0, 1.0) * PI * 0.5) * (1.0 - maxf(0.0, (prog - 0.72) / 0.28))
	var col: Color = active_tornado["color"]
	if bool(active_tornado["rainbow"]):
		col = VapeData.get_rainbow_color(_time * 0.5, 0.65, 1.0)

	# Stacked swirling helical funnel rings
	var layers := 18
	for i in range(layers):
		var frac: float = float(i) / float(layers - 1)
		var y: float = base.y - frac * h
		var sway: float = sin(spin * 0.8 + frac * 5.5) * (10.0 + frac * 22.0)
		var rx: float = lerpf(16.0, 66.0 + energy * 34.0, pow(frac, 1.15))
		var ry: float = rx * 0.28
		var center := Vector2(base.x + sway, y)
		var pts := PackedVector2Array()
		for k in range(21):
			var a: float = spin + float(i) * 0.6 + (float(k) / 20.0) * TAU
			pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
		var layer_a: float = alpha * lerpf(0.75, 0.38, frac)
		draw_polyline(pts, Color(col.r, col.g, col.b, layer_a * 0.65), lerpf(12.0, 18.0, frac), true)
		draw_polyline(pts, Color(1.0, 1.0, 1.0, layer_a * 0.45), 3.4, true)

	# Interactive Swipe Cue if not yet boosted
	if not bool(active_tornado.get("bonus_awarded", false)):
		var font: Font = ThemeDB.fallback_font
		if font:
			var pct := int(round(energy * 100.0))
			draw_string(
				font,
				base + Vector2(-120.0, -h - 22.0),
				"SWIPE MOUSE / A-D TO WHIP! (%d%%)" % pct,
				HORIZONTAL_ALIGNMENT_CENTER,
				240.0,
				15,
				Color(1.0, 0.90, 0.30, alpha)
			)
