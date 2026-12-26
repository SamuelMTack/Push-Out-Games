extends Node2D
class_name DopeiusStage

## Animated Vape Nation Arena Stage:
## - Sweeping neon spotlights, Roman synthwave columns, bouncing hype crowd
## - Animated Dopeius MaxNicius holding YOUR live custom-built Vape Rig
## - 3 Expressive Contest Judges holding up popping 1-10 Score Paddles!

var time: float = 0.0
var hype_level: float = 0.0 # 0.0 .. 1.0
var pose_state: String = "idle" # idle, inhale, o_ring, dragon, ghost, tornado, cough, nova
var pose_timer: float = 0.0
var is_firing: bool = false
var heat_level: float = 0.0
var charge_level: float = 0.0
var exhale_ratio: float = 0.0 # > 0 shows glowing exhale trick window arc

var accent_color: Color = Color(0.25, 0.92, 1.0)
var secondary_color: Color = Color(1.0, 0.24, 0.72)

var _shake_amount: float = 0.0
var _judge_scores: Array[float] = [0.0, 0.0, 0.0]
var _judge_pop_timer: float = 0.0
var _judge_jump: float = 0.0
var _crowd_seeds: Array[float] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for _i in range(42):
		_crowd_seeds.append(rng.randf() * TAU)


func set_pose(new_pose: String, duration: float = 0.65) -> void:
	pose_state = new_pose
	pose_timer = duration


func trigger_judge_scores(scores: Array[float]) -> void:
	for i in range(mini(3, scores.size())):
		_judge_scores[i] = scores[i]
	_judge_pop_timer = 2.6
	_judge_jump = 1.0


func add_shake(amount: float) -> void:
	_shake_amount = maxf(_shake_amount, amount)


func _process(delta: float) -> void:
	time += delta
	if pose_timer > 0.0:
		pose_timer -= delta
		if pose_timer <= 0.0 and not is_firing:
			pose_state = "idle"
	if _judge_pop_timer > 0.0:
		_judge_pop_timer = maxf(0.0, _judge_pop_timer - delta)
	_judge_jump = maxf(0.0, _judge_jump - delta * 3.2)
	_shake_amount = maxf(0.0, _shake_amount - delta * 26.0)
	if _shake_amount > 0.1:
		position = Vector2(randf_range(-_shake_amount, _shake_amount), randf_range(-_shake_amount, _shake_amount))
	else:
		position = Vector2.ZERO
	queue_redraw()


func _vp_size() -> Vector2:
	return get_viewport_rect().size


func get_hero_anchor() -> Vector2:
	var vp := _vp_size()
	return Vector2(vp.x * 0.27, vp.y * 0.69)


func get_mouth_pos() -> Vector2:
	var base := get_hero_anchor()
	var head_offset := Vector2(18.0, -182.0)
	if pose_state == "dragon":
		head_offset = Vector2(10.0, -198.0)
	elif pose_state == "cough":
		head_offset = Vector2(30.0, -162.0)
	elif pose_state == "nova":
		head_offset = Vector2(14.0, -212.0)
	return base + head_offset


func get_nose_pos() -> Vector2:
	return get_mouth_pos() + Vector2(2.0, -16.0)


func get_table_pos() -> Vector2:
	var vp := _vp_size()
	return Vector2(vp.x * 0.56, vp.y * 0.66)


func get_hero_center() -> Vector2:
	return get_hero_anchor() + Vector2(0.0, -135.0)


func _draw() -> void:
	var vp := _vp_size()
	var stats: Dictionary = VapeData.get_rig_stats()

	_draw_spotlights(vp)
	_draw_arena_columns(vp)
	_draw_hype_crowd(vp)
	_draw_stage_deck(vp)
	_draw_judges_desk(vp)
	_draw_dopeius(stats)


func _draw_spotlights(vp: Vector2) -> void:
	var speed: float = 0.85 + hype_level * 1.4
	var beams := [
		{"x": vp.x * 0.16, "ang": sin(time * speed) * 0.34 + 0.18, "col": accent_color},
		{"x": vp.x * 0.48, "ang": sin(time * speed * 1.2 + 1.8) * 0.38, "col": secondary_color},
		{"x": vp.x * 0.82, "ang": sin(time * speed * 0.9 + 3.4) * 0.34 - 0.18, "col": Color(1.0, 0.85, 0.25)},
	]
	for b in beams:
		var top := Vector2(float(b["x"]), -20.0)
		var ang: float = float(b["ang"])
		var dir := Vector2(sin(ang), cos(ang))
		var perp := Vector2(cos(ang), -sin(ang))
		var length: float = vp.y * 1.05
		var c: Color = b["col"]
		var alpha: float = 0.08 + hype_level * 0.09
		var poly := PackedVector2Array([
			top - perp * 16.0,
			top + perp * 16.0,
			top + dir * length + perp * 145.0,
			top + dir * length - perp * 145.0,
		])
		draw_colored_polygon(poly, Color(c.r, c.g, c.b, alpha))


func _draw_arena_columns(vp: Vector2) -> void:
	# Stylized Roman synthwave pillars flanking the stage
	for side in [0.0, 1.0]:
		var x: float = 34.0 if side < 0.5 else vp.x - 34.0
		var col_top: float = vp.y * 0.10
		var col_bot: float = vp.y * 0.78
		var col_w: float = 44.0
		var rect := Rect2(x - col_w * 0.5, col_top, col_w, col_bot - col_top)
		draw_rect(rect, Color(0.11, 0.07, 0.20, 0.88), true)
		draw_rect(rect, Color(accent_color.r, accent_color.g, accent_color.b, 0.38), false, 2.0)
		# Fluted neon lines
		for fi in [-10.0, 0.0, 10.0]:
			draw_line(
				Vector2(x + float(fi), col_top + 18.0),
				Vector2(x + float(fi), col_bot - 18.0),
				Color(secondary_color.r, secondary_color.g, secondary_color.b, 0.22),
				2.0
			)
		# Gold capital & base
		draw_rect(Rect2(x - 30.0, col_top - 10.0, 60.0, 14.0), Color(0.95, 0.78, 0.25, 0.75), true)
		draw_rect(Rect2(x - 30.0, col_bot - 6.0, 60.0, 14.0), Color(0.95, 0.78, 0.25, 0.75), true)


func _draw_hype_crowd(vp: Vector2) -> void:
	# Silhouetted hype audience bouncing along the horizon!
	var base_y: float = vp.y * 0.65
	var count: int = _crowd_seeds.size()
	var bounce_spd: float = 4.2 + hype_level * 6.5
	for i in range(count):
		var frac: float = float(i) / float(count - 1)
		var x: float = lerpf(60.0, vp.x - 60.0, frac)
		var seed_v: float = _crowd_seeds[i]
		var jump: float = absf(sin(time * bounce_spd + seed_v)) * (4.0 + hype_level * 18.0)
		var head_r: float = 10.0 + fmod(seed_v * 3.1, 4.0)
		var hy: float = base_y - 16.0 - jump
		var sil := Color(0.05, 0.03, 0.11, 0.92)
		# Shoulders + head
		draw_circle(Vector2(x, hy + 18.0), head_r * 1.45, sil)
		draw_circle(Vector2(x, hy), head_r, sil)
		# Raised hype hands when hype > 0.35!
		if hype_level > 0.32 and int(seed_v * 10.0) % 2 == 0:
			var arm_wave: float = sin(time * 9.0 + seed_v) * 6.0
			draw_line(Vector2(x - 9.0, hy + 12.0), Vector2(x - 14.0 + arm_wave, hy - 14.0), sil, 5.0)
			draw_line(Vector2(x + 9.0, hy + 12.0), Vector2(x + 14.0 - arm_wave, hy - 14.0), sil, 5.0)
			if hype_level > 0.68 and int(seed_v * 17.0) % 3 == 0:
				# Glowing lightstick / phone light
				var glow_c := accent_color if i % 2 == 0 else secondary_color
				draw_circle(Vector2(x + 14.0 - arm_wave, hy - 16.0), 4.2, Color(glow_c.r, glow_c.g, glow_c.b, 0.9))


func _draw_stage_deck(vp: Vector2) -> void:
	# Elevated stage floor + neon LED trim
	var deck_y: float = vp.y * 0.66
	var deck_poly := PackedVector2Array([
		Vector2(0.0, deck_y),
		Vector2(vp.x, deck_y),
		Vector2(vp.x, vp.y),
		Vector2(0.0, vp.y),
	])
	draw_colored_polygon(deck_poly, Color(0.06, 0.03, 0.13, 0.92))
	# Glowing stage rim strip
	draw_line(Vector2(0.0, deck_y), Vector2(vp.x, deck_y), accent_color, 4.0)
	draw_line(Vector2(0.0, deck_y + 4.0), Vector2(vp.x, deck_y + 4.0), Color(secondary_color.r, secondary_color.g, secondary_color.b, 0.65), 2.5)

	# Sleek Tornado / Trick Glass Table in center-right of stage
	var tbl := get_table_pos()
	draw_rect(Rect2(tbl.x - 115.0, tbl.y - 8.0, 230.0, 12.0), Color(0.20, 0.85, 1.0, 0.35), true)
	draw_rect(Rect2(tbl.x - 115.0, tbl.y - 8.0, 230.0, 12.0), Color(0.40, 0.95, 1.0, 0.8), false, 2.0)
	draw_line(Vector2(tbl.x - 90.0, tbl.y + 4.0), Vector2(tbl.x - 95.0, tbl.y + 58.0), Color(0.45, 0.50, 0.68), 6.0)
	draw_line(Vector2(tbl.x + 90.0, tbl.y + 4.0), Vector2(tbl.x + 95.0, tbl.y + 58.0), Color(0.45, 0.50, 0.68), 6.0)


func _draw_judges_desk(vp: Vector2) -> void:
	var desk_cx: float = vp.x * 0.79
	var desk_y: float = vp.y * 0.64
	var desk_w: float = 290.0

	var judges := [
		{"name": "CHAD", "ox": -88.0, "skin": Color(0.95, 0.76, 0.64), "shirt": Color(0.16, 0.55, 0.92), "hat": Color(1.0, 0.25, 0.55)},
		{"name": "VAPORINA", "ox": 0.0, "skin": Color(0.86, 0.64, 0.50), "shirt": Color(0.75, 0.20, 0.88), "hat": Color(0.22, 0.96, 1.0)},
		{"name": "SUB-OHM", "ox": 88.0, "skin": Color(0.58, 0.38, 0.28), "shirt": Color(0.18, 0.22, 0.32), "hat": Color(1.0, 0.82, 0.22)},
	]

	var font: Font = ThemeDB.fallback_font

	for i in range(3):
		var j: Dictionary = judges[i]
		var jx: float = desk_cx + float(j["ox"])
		var bob: float = sin(time * (3.6 + hype_level * 4.0) + float(i) * 1.4) * 3.5 + _judge_jump * 14.0
		var jy: float = desk_y - 38.0 - bob

		# Torso
		draw_circle(Vector2(jx, jy + 26.0), 26.0, j["shirt"])
		# Head
		draw_circle(Vector2(jx, jy - 8.0), 18.0, j["skin"])
		# Distinct judge accessories
		if i == 0:
			# Chad's backwards snapback + shades
			draw_arc(Vector2(jx, jy - 12.0), 18.0, PI, TAU, 18, j["hat"], 8.0)
			draw_rect(Rect2(jx - 26.0, jy - 17.0, 14.0, 5.0), j["hat"], true)
			draw_rect(Rect2(jx - 13.0, jy - 11.0, 26.0, 6.0), Color(0.06, 0.08, 0.14), true)
		elif i == 1:
			# Lady Vaporina neon visor + glam hair
			draw_circle(Vector2(jx - 14.0, jy - 8.0), 10.0, Color(0.95, 0.22, 0.78))
			draw_circle(Vector2(jx + 14.0, jy - 8.0), 10.0, Color(0.95, 0.22, 0.78))
			draw_rect(Rect2(jx - 16.0, jy - 12.0, 32.0, 8.0), Color(0.22, 0.96, 1.0, 0.92), true)
		else:
			# MC Sub-Ohm oversized golden headphones
			draw_arc(Vector2(jx, jy - 10.0), 20.0, PI, TAU, 18, j["hat"], 4.5)
			draw_circle(Vector2(jx - 19.0, jy - 8.0), 7.5, j["hat"])
			draw_circle(Vector2(jx + 19.0, jy - 8.0), 7.5, j["hat"])
			draw_rect(Rect2(jx - 12.0, jy - 10.0, 24.0, 5.0), Color(0.10, 0.10, 0.16), true)

		# Popping Judge Score Paddle!
		if _judge_pop_timer > 0.0 and _judge_scores[i] > 0.0:
			var sc: float = _judge_scores[i]
			var pop_scale: float = minf(1.0, (2.6 - _judge_pop_timer) * 6.5) * minf(1.0, _judge_pop_timer * 2.5)
			var py: float = jy - 54.0 - pop_scale * 24.0
			var paddle_col := Color(1.0, 0.88, 0.24) if sc >= 9.5 else Color(0.95, 0.98, 1.0)
			# Paddle stick + glowing card
			draw_line(Vector2(jx + 14.0, jy + 4.0), Vector2(jx + 14.0, py + 16.0), Color(0.75, 0.65, 0.45), 3.5)
			var card := Rect2(jx - 12.0, py - 18.0, 52.0, 34.0)
			draw_rect(card, paddle_col, true)
			draw_rect(card, Color(0.12, 0.05, 0.24), false, 2.5)
			if font:
				var sc_txt := "10!" if sc >= 9.95 else ("%.1f" % sc)
				draw_string(font, Vector2(card.position.x + 2.0, card.position.y + 24.0), sc_txt, HORIZONTAL_ALIGNMENT_CENTER, 48.0, 19, Color(0.10, 0.04, 0.20))

	# Front Judge Desk Panel with "JUDGES" glowing sign
	var desk_rect := Rect2(desk_cx - desk_w * 0.5, desk_y - 12.0, desk_w, 64.0)
	draw_rect(desk_rect, Color(0.10, 0.06, 0.22), true)
	draw_rect(desk_rect, secondary_color, false, 3.0)
	draw_rect(Rect2(desk_rect.position.x + 12.0, desk_rect.position.y + 8.0, desk_w - 24.0, 4.0), accent_color, true)
	if font:
		draw_string(
			font,
			Vector2(desk_rect.position.x, desk_rect.position.y + 40.0),
			"VAPE NATION JUDGES",
			HORIZONTAL_ALIGNMENT_CENTER,
			desk_w,
			16,
			Color(1.0, 0.88, 0.35)
		)


func _draw_dopeius(stats: Dictionary) -> void:
	var anchor := get_hero_anchor()
	var breath: float = sin(time * 2.8) * 3.5
	var levitate: float = 0.0
	var tilt: float = 0.0
	var cough_shake: Vector2 = Vector2.ZERO

	if pose_state == "nova":
		levitate = -24.0 - sin(time * 8.0) * 6.0
	elif pose_state == "dragon":
		tilt = -0.14
	elif pose_state == "cough":
		tilt = 0.18
		cough_shake = Vector2(sin(time * 42.0) * 5.0, cos(time * 36.0) * 3.0)
	elif pose_state == "inhale" or is_firing:
		tilt = 0.05

	var base := anchor + Vector2(0.0, breath + levitate) + cough_shake

	# Imperial Golden Aura when Hype is high or unleashing MAXNICIUS NOVA!
	if hype_level > 0.72 or pose_state == "nova":
		var aura_a: float = 0.48 if pose_state == "nova" else (hype_level - 0.72) * 0.9
		for ray_i in range(12):
			var a: float = time * 0.7 + float(ray_i) * (TAU / 12.0)
			var p0 := base + Vector2(0.0, -135.0)
			var p1 := p0 + Vector2(cos(a - 0.08), sin(a - 0.08)) * 185.0
			var p2 := p0 + Vector2(cos(a + 0.08), sin(a + 0.08)) * 185.0
			draw_colored_polygon(PackedVector2Array([p0, p1, p2]), Color(1.0, 0.86, 0.24, aura_a * 0.32))

	# Shadow on stage floor
	draw_ellipse_approx(anchor + Vector2(0.0, 6.0), 68.0, 14.0, Color(0.0, 0.0, 0.0, 0.42))

	# Flowing Royal Purple Imperial Cape behind body
	var cape_wave: float = sin(time * 3.8) * 10.0 + (18.0 if pose_state == "nova" else 0.0)
	var cape_pts := PackedVector2Array([
		base + Vector2(-42.0, -148.0),
		base + Vector2(36.0, -148.0),
		base + Vector2(68.0 + cape_wave * 0.4, -4.0),
		base + Vector2(-88.0 - cape_wave, 2.0),
	])
	draw_colored_polygon(cape_pts, Color(0.38, 0.08, 0.56))
	draw_polyline(PackedVector2Array([cape_pts[0], cape_pts[3], cape_pts[2], cape_pts[1]]), Color(1.0, 0.82, 0.24), 4.0, true)

	# Legs / Stance
	draw_rect(Rect2(base.x - 32.0, base.y - 68.0, 24.0, 68.0), Color(0.14, 0.12, 0.24), true)
	draw_rect(Rect2(base.x + 8.0, base.y - 68.0, 24.0, 68.0), Color(0.14, 0.12, 0.24), true)
	# Gold-trimmed boots
	draw_rect(Rect2(base.x - 36.0, base.y - 16.0, 32.0, 16.0), Color(0.95, 0.78, 0.24), true)
	draw_rect(Rect2(base.x + 6.0, base.y - 16.0, 34.0, 16.0), Color(0.95, 0.78, 0.24), true)

	# White & Gold Roman Imperial Toga / Jacket Torso
	var torso_pts := PackedVector2Array([
		base + Vector2(-46.0, -152.0),
		base + Vector2(46.0, -152.0),
		base + Vector2(36.0, -62.0),
		base + Vector2(-36.0, -62.0),
	])
	draw_colored_polygon(torso_pts, Color(0.95, 0.93, 0.98))
	# Diagonal purple-gold sash
	var sash := PackedVector2Array([
		base + Vector2(-44.0, -150.0),
		base + Vector2(-18.0, -152.0),
		base + Vector2(36.0, -66.0),
		base + Vector2(12.0, -64.0),
	])
	draw_colored_polygon(sash, Color(0.56, 0.14, 0.82))
	draw_polyline(PackedVector2Array([sash[0], sash[3]]), Color(1.0, 0.84, 0.25), 3.0)
	draw_polyline(PackedVector2Array([sash[1], sash[2]]), Color(1.0, 0.84, 0.25), 3.0)

	# Heavy Gold Chain + "DM" Medallion!
	draw_arc(base + Vector2(0.0, -148.0), 34.0, 0.25, PI - 0.25, 16, Color(1.0, 0.84, 0.24), 5.0)
	draw_circle(base + Vector2(0.0, -112.0), 14.0, Color(1.0, 0.84, 0.24))
	draw_circle(base + Vector2(0.0, -112.0), 10.5, Color(0.32, 0.08, 0.48))
	var font: Font = ThemeDB.fallback_font
	if font:
		draw_string(font, base + Vector2(-12.0, -107.0), "DM", HORIZONTAL_ALIGNMENT_CENTER, 24.0, 12, Color(1.0, 0.92, 0.35))

	# Head & Neck
	var head_c := base + Vector2(tilt * 36.0, -192.0 + absf(tilt) * 16.0)
	draw_rect(Rect2(head_c.x - 12.0, head_c.y + 22.0, 24.0, 22.0), Color(0.92, 0.72, 0.58), true)
	# Swept Roman hair back
	draw_circle(head_c + Vector2(-6.0, -10.0), 34.0, Color(0.20, 0.12, 0.16))
	# Face
	draw_circle(head_c, 31.0, Color(0.96, 0.78, 0.64))
	# Heroic jawline & smirk / O-mouth / Dragon roar / Cough!
	var mouth_c := head_c + Vector2(14.0, 12.0)
	if pose_state == "o_ring" or pose_state == "ghost":
		# Crisp "O" mouth blowing rings!
		draw_circle(mouth_c, 7.5, Color(0.28, 0.08, 0.14))
		draw_arc(mouth_c, 8.2, 0.0, TAU, 18, Color(0.84, 0.56, 0.48), 2.5)
	elif pose_state == "dragon" or pose_state == "nova":
		# Epic roar mouth
		draw_ellipse_approx(mouth_c, 10.0, 6.5, Color(0.32, 0.06, 0.12))
	elif pose_state == "cough":
		# Wavy grimace
		draw_arc(mouth_c + Vector2(0.0, 4.0), 8.0, PI + 0.3, TAU - 0.3, 12, Color(0.32, 0.08, 0.12), 3.0)
	else:
		# Confident champion grin
		draw_arc(mouth_c + Vector2(-2.0, -2.0), 9.0, 0.15, PI - 0.35, 12, Color(1.0, 1.0, 1.0), 4.0)

	# Glowing Cyan Neon Shutter Sunglasses!
	var shades_col := Color(0.18, 0.96, 1.0) if pose_state != "cough" else Color(1.0, 0.35, 0.25)
	if hype_level > 0.85 or pose_state == "nova":
		shades_col = VapeData.get_rainbow_color(time * 0.8, 0.75, 1.0)
	var sh_rect := Rect2(head_c.x - 18.0, head_c.y - 12.0, 46.0, 14.0)
	draw_rect(sh_rect, Color(0.04, 0.06, 0.14), true)
	draw_rect(sh_rect, shades_col, false, 2.6)
	# Shutter slats
	for sy in [3.0, 7.0, 11.0]:
		draw_line(
			Vector2(sh_rect.position.x + 2.0, sh_rect.position.y + float(sy)),
			Vector2(sh_rect.end.x - 2.0, sh_rect.position.y + float(sy)),
			shades_col,
			1.6
		)

	# Gleaming Golden Roman Laurel Wreath Crown!
	var laurel_col := Color(1.0, 0.84, 0.24)
	var laurel_hi := Color(1.0, 0.96, 0.65)
	for side in [-1.0, 1.0]:
		for li in range(5):
			var ang: float = -PI * 0.5 + side * (0.28 + float(li) * 0.24)
			var lp := head_c + Vector2(cos(ang) * 33.0, sin(ang) * 30.0 - 4.0)
			var leaf_dir := Vector2(cos(ang + side * 0.5), sin(ang + side * 0.5)) * 10.0
			draw_line(lp, lp + leaf_dir, laurel_col, 5.5)
			draw_line(lp, lp + leaf_dir * 0.7, laurel_hi, 2.0)

	# Back Arm (left fist pump / tornado gesture)
	var left_hand := base + Vector2(-56.0, -104.0)
	if pose_state == "nova":
		left_hand = base + Vector2(-68.0, -210.0)
	elif pose_state == "tornado":
		left_hand = base + Vector2(90.0 + sin(time * 22.0) * 28.0, -105.0)
	draw_line(base + Vector2(-40.0, -142.0), left_hand, Color(0.92, 0.72, 0.58), 14.0)
	draw_circle(left_hand, 11.0, Color(0.96, 0.78, 0.64))

	# Front Arm holding YOUR LIVE CUSTOM VAPE RIG!
	var rig_pos := base + Vector2(64.0, -112.0)
	if is_firing or pose_state == "inhale":
		# Brings vape right up to Dopeius's mouth!
		rig_pos = mouth_c + Vector2(22.0, 56.0)
	elif pose_state == "nova":
		rig_pos = base + Vector2(78.0, -175.0)
	elif pose_state == "cough":
		rig_pos = base + Vector2(56.0, -86.0)

	draw_line(base + Vector2(36.0, -140.0), rig_pos + Vector2(-8.0, 18.0), Color(0.92, 0.72, 0.58), 14.0)
	# Render the exact equipped custom Vape Rig in his hand!
	VapeRigRenderer.draw_vape_rig(self, rig_pos, 0.44, stats, time, is_firing, heat_level, false)
	# Hand gripping the mod
	draw_circle(rig_pos + Vector2(-4.0, 14.0), 11.5, Color(0.96, 0.78, 0.64))

	# Exhale Trick Window Radial Ring around Dopeius's mouth when vapor is loaded!
	if exhale_ratio > 0.01:
		var arc_c := mouth_c + Vector2(26.0, -4.0)
		var juice_c: Color = stats.get("juice_color", Color(0.3, 0.95, 1.0))
		if bool(stats.get("is_rainbow", false)):
			juice_c = VapeData.get_rainbow_color(time * 0.7, 0.75, 1.0)
		draw_arc(arc_c, 28.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(exhale_ratio, 0.0, 1.0), 28, juice_c, 5.0, true)
		draw_arc(arc_c, 33.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(exhale_ratio, 0.0, 1.0), 28, Color(1.0, 1.0, 1.0, 0.45), 2.0, true)


func draw_ellipse_approx(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(24):
		var a: float = (float(i) / 24.0) * TAU
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)
