extends Control
class_name VapeRigRenderer

## Procedural high-detail live custom vape rig renderer.
## Used both in the Imperial Mod Workshop (large preview with test-fire plume)
## and as a static draw helper so Dopeius MaxNicius holds YOUR exact custom rig on stage!

var rig_scale: float = 1.0
var is_firing: bool = false
var heat_level: float = 0.0
var _time: float = 0.0
var _test_puffs: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	if is_firing:
		heat_level = minf(1.0, heat_level + delta * 0.85)
		_spawn_test_puff()
	else:
		heat_level = maxf(0.0, heat_level - delta * 0.55)

	# Update preview plumes
	for i in range(_test_puffs.size() - 1, -1, -1):
		var p: Dictionary = _test_puffs[i]
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) >= float(p["life"]):
			_test_puffs.remove_at(i)
			continue
		var pos: Vector2 = p["pos"]
		var vel: Vector2 = p["vel"]
		vel.x += sin(_time * 4.5 + float(p["seed"])) * 32.0 * delta
		vel *= pow(0.35, delta)
		pos += vel * delta
		p["pos"] = pos
		p["vel"] = vel
		p["radius"] = float(p["radius"]) + float(p["grow"]) * delta
	queue_redraw()


func _spawn_test_puff() -> void:
	var stats: Dictionary = VapeData.get_rig_stats()
	var center := Vector2(size.x * 0.5, size.y * 0.58)
	var tip_pos := center + Vector2(0.0, -118.0 * rig_scale)
	var cloud_scale: float = lerpf(0.75, 1.55, float(stats.get("cloud_power", 20.0)) / 100.0)
	var base_col: Color = stats.get("juice_color", Color(0.8, 0.95, 1.0))
	if bool(stats.get("is_rainbow", false)):
		base_col = VapeData.get_rainbow_color(_time * 0.45 + randf() * 0.15, 0.65, 1.0)
	for _k in range(2):
		_test_puffs.append({
			"pos": tip_pos + Vector2(randf_range(-8.0, 8.0), randf_range(-4.0, 4.0)),
			"vel": Vector2(randf_range(-48.0, 48.0), randf_range(-165.0, -95.0)) * cloud_scale,
			"radius": randf_range(10.0, 18.0) * rig_scale * cloud_scale,
			"grow": randf_range(34.0, 62.0) * cloud_scale,
			"age": 0.0,
			"life": randf_range(0.85, 1.45),
			"color": base_col,
			"seed": randf() * TAU,
		})


func _draw() -> void:
	var stats: Dictionary = VapeData.get_rig_stats()
	var center := Vector2(size.x * 0.5, size.y * 0.60)

	# Draw test puffs behind/around top of rig
	for p in _test_puffs:
		var prog: float = clampf(float(p["age"]) / maxf(float(p["life"]), 0.01), 0.0, 1.0)
		var alpha: float = sin(prog * PI) * (1.0 - prog * 0.35) * 0.52
		var col: Color = p["color"]
		var pos: Vector2 = p["pos"]
		var rad: float = float(p["radius"])
		draw_circle(pos, rad * 1.35, Color(col.r, col.g, col.b, alpha * 0.32))
		draw_circle(pos, rad, Color(col.r, col.g, col.b, alpha * 0.65))
		draw_circle(pos + Vector2(-rad * 0.2, -rad * 0.2), rad * 0.55, Color(1.0, 1.0, 1.0, alpha * 0.35))

	draw_vape_rig(self, center, rig_scale, stats, _time, is_firing, heat_level, true)


## Reusable static renderer so Dopeius's hand on stage renders the exact same customized rig!
static func draw_vape_rig(
	canvas: CanvasItem,
	origin: Vector2,
	s: float,
	stats: Dictionary,
	t: float,
	firing: bool,
	heat: float,
	show_aura: bool = false
) -> void:
	var shape: String = str(stats.get("mod_shape", "stick"))
	var base_col: Color = stats.get("mod_base", Color(0.45, 0.48, 0.55))
	var accent_col: Color = stats.get("mod_accent", Color(0.25, 0.9, 1.0))
	var tank_style: String = str(stats.get("tank_style", "clearo"))
	var tip_style: String = str(stats.get("tip_style", "std"))
	var juice_col: Color = stats.get("juice_color", Color(0.75, 0.96, 1.0))
	var is_rainbow_juice: bool = bool(stats.get("is_rainbow", false))
	var finish_glow: Color = stats.get("finish_glow", Color(0.25, 0.8, 1.0, 0.3))
	var finish_trim: Color = stats.get("finish_trim", Color(0.75, 0.8, 0.88))
	var finish_pulse: bool = bool(stats.get("finish_pulse", false))
	var finish_rainbow: bool = bool(stats.get("finish_rainbow", false))
	var airflow: float = float(stats.get("airflow", 0.55))
	var watt: float = float(stats.get("wattage", 55.0))

	if is_rainbow_juice:
		juice_col = Color.from_hsv(fposmod(t * 0.25, 1.0), 0.72, 1.0)
	if finish_rainbow:
		finish_glow = Color.from_hsv(fposmod(t * 0.35 + 0.3, 1.0), 0.85, 1.0, 0.95)
		finish_trim = Color.from_hsv(fposmod(t * 0.35, 1.0), 0.55, 1.0, 1.0)

	var pulse_val: float = 0.75 + 0.25 * sin(t * 4.2) if finish_pulse else 0.35
	if firing:
		pulse_val = 1.15

	# Dimensions by mod chassis
	var body_w: float = 42.0 * s
	var body_h: float = 112.0 * s
	if shape == "stick":
		body_w = 28.0 * s
		body_h = 110.0 * s
	elif shape == "brick":
		body_w = 56.0 * s
		body_h = 108.0 * s
	elif shape == "stealth":
		body_w = 48.0 * s
		body_h = 116.0 * s
	elif shape == "column":
		body_w = 54.0 * s
		body_h = 118.0 * s
	elif shape == "reactor":
		body_w = 64.0 * s
		body_h = 120.0 * s

	var body_top: float = origin.y - body_h * 0.38
	var body_rect := Rect2(origin.x - body_w * 0.5, body_top, body_w, body_h)

	# RGB / Holographic ambient aura
	if show_aura or finish_pulse:
		var aura_a: float = finish_glow.a * (0.24 if show_aura else 0.16) * pulse_val
		canvas.draw_circle(origin + Vector2(0.0, -8.0 * s), body_h * 0.82, Color(finish_glow.r, finish_glow.g, finish_glow.b, aura_a * 0.45))
		canvas.draw_circle(origin + Vector2(0.0, -8.0 * s), body_h * 0.52, Color(finish_glow.r, finish_glow.g, finish_glow.b, aura_a * 0.75))

	# --- 1. BOX MOD CHASSIS ---
	if shape == "stealth":
		var pts := PackedVector2Array([
			Vector2(body_rect.position.x + 8.0 * s, body_rect.position.y),
			Vector2(body_rect.end.x - 8.0 * s, body_rect.position.y),
			Vector2(body_rect.end.x, body_rect.position.y + 18.0 * s),
			Vector2(body_rect.end.x - 4.0 * s, body_rect.end.y - 10.0 * s),
			Vector2(body_rect.end.x - 14.0 * s, body_rect.end.y),
			Vector2(body_rect.position.x + 14.0 * s, body_rect.end.y),
			Vector2(body_rect.position.x + 4.0 * s, body_rect.end.y - 10.0 * s),
			Vector2(body_rect.position.x, body_rect.position.y + 18.0 * s),
		])
		canvas.draw_colored_polygon(pts, base_col)
		var outline := pts.duplicate()
		outline.append(pts[0])
		canvas.draw_polyline(outline, finish_trim, 2.2 * s, true)
	elif shape == "reactor":
		# Cryo side fins
		for side in [-1.0, 1.0]:
			for f_idx in range(4):
				var fy: float = body_rect.position.y + (22.0 + float(f_idx) * 20.0) * s
				var fin_x: float = origin.x + side * (body_w * 0.5 + 8.0 * s)
				canvas.draw_line(
					Vector2(origin.x + side * body_w * 0.46, fy),
					Vector2(fin_x, fy - 4.0 * s),
					finish_trim, 4.5 * s
				)
		canvas.draw_rect(body_rect, base_col, true)
		canvas.draw_rect(body_rect, finish_trim, false, 2.5 * s)
		# Central plasma reactor core
		var core_c := Vector2(origin.x, body_rect.position.y + body_h * 0.56)
		var core_col: Color = juice_col.lerp(Color(1.0, 0.4, 0.1), heat * 0.6)
		canvas.draw_circle(core_c, 18.0 * s, Color(core_col.r, core_col.g, core_col.b, 0.28 * pulse_val))
		canvas.draw_circle(core_c, 11.5 * s, core_col)
		canvas.draw_circle(core_c, 5.5 * s, Color(1.0, 1.0, 1.0, 0.9))
	else:
		canvas.draw_rect(body_rect, base_col, true)
		# Metallic side highlight
		canvas.draw_rect(
			Rect2(body_rect.position.x + 4.0 * s, body_rect.position.y + 4.0 * s, body_w * 0.22, body_h - 8.0 * s),
			Color(1.0, 1.0, 1.0, 0.14),
			true
		)
		canvas.draw_rect(body_rect, finish_trim, false, 2.2 * s)

	# Special chassis detailing
	if shape == "brick":
		# Synthwave grid accent stripes
		for gi in range(3):
			var gy: float = body_rect.end.y - (18.0 + float(gi) * 9.0) * s
			canvas.draw_line(
				Vector2(body_rect.position.x + 6.0 * s, gy),
				Vector2(body_rect.end.x - 6.0 * s, gy),
				accent_col, 2.0 * s
			)
	elif shape == "column":
		# Roman fluted marble grooves + gold cap/base
		canvas.draw_rect(Rect2(body_rect.position.x - 4.0 * s, body_rect.position.y, body_w + 8.0 * s, 10.0 * s), accent_col, true)
		canvas.draw_rect(Rect2(body_rect.position.x - 4.0 * s, body_rect.end.y - 10.0 * s, body_w + 8.0 * s, 10.0 * s), accent_col, true)
		for fl in [-0.28, -0.10, 0.10, 0.28]:
			var fx: float = origin.x + body_w * float(fl)
			canvas.draw_line(
				Vector2(fx, body_rect.position.y + 13.0 * s),
				Vector2(fx, body_rect.end.y - 13.0 * s),
				Color(0.72, 0.68, 0.60, 0.7), 2.0 * s
			)

	# RGB LED strips along edges
	if finish_pulse or finish_rainbow:
		var led_col := Color(finish_glow.r, finish_glow.g, finish_glow.b, clampf(0.55 + 0.45 * pulse_val, 0.2, 1.0))
		canvas.draw_line(
			Vector2(body_rect.position.x + 3.0 * s, body_rect.position.y + 12.0 * s),
			Vector2(body_rect.position.x + 3.0 * s, body_rect.end.y - 12.0 * s),
			led_col, 2.6 * s
		)
		canvas.draw_line(
			Vector2(body_rect.end.x - 3.0 * s, body_rect.position.y + 12.0 * s),
			Vector2(body_rect.end.x - 3.0 * s, body_rect.end.y - 12.0 * s),
			led_col, 2.6 * s
		)

	# OLED Wattage Screen (except tiny stick gets LED indicator)
	if shape != "stick" and shape != "reactor":
		var scr := Rect2(origin.x - body_w * 0.28, body_rect.position.y + 18.0 * s, body_w * 0.56, 36.0 * s)
		canvas.draw_rect(scr, Color(0.04, 0.06, 0.11), true)
		canvas.draw_rect(scr, accent_col, false, 1.4 * s)
		# Mini wattage bar inside screen
		var max_w: float = maxf(float(stats.get("max_watt", 80.0)), 1.0)
		var w_fill: float = clampf(watt / max_w, 0.1, 1.0)
		canvas.draw_rect(
			Rect2(scr.position.x + 4.0 * s, scr.end.y - 10.0 * s, (scr.size.x - 8.0 * s) * w_fill, 5.0 * s),
			accent_col.lerp(Color(1.0, 0.3, 0.2), heat),
			true
		)
		if show_aura and s >= 0.8:
			var font: Font = ThemeDB.fallback_font
			if font:
				canvas.draw_string(
					font,
					Vector2(scr.position.x + 3.0 * s, scr.position.y + 18.0 * s),
					"%dW" % int(round(watt)),
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					maxi(8, int(round(10.0 * s))),
					Color(0.85, 0.98, 1.0)
				)
	else:
		# Glowing fire ring LED
		var led_y: float = body_rect.position.y + 24.0 * s
		var dot_col: Color = Color(1.0, 0.35, 0.18) if firing else accent_col
		canvas.draw_circle(Vector2(origin.x, led_y), 5.0 * s, dot_col)

	# Side Fire Trigger Button
	var btn_rect := Rect2(body_rect.end.x - 1.0 * s, body_rect.position.y + 16.0 * s, 6.0 * s, 22.0 * s)
	canvas.draw_rect(btn_rect, Color(1.0, 0.45, 0.2) if firing else finish_trim, true)

	# --- 2. 510 THREAD COLLAR + ATOMIZER / TANK ---
	var collar_w: float = minf(body_w * 0.78, 34.0 * s)
	var collar_h: float = 8.0 * s
	var tank_base_y: float = body_top - collar_h
	canvas.draw_rect(Rect2(origin.x - collar_w * 0.5, tank_base_y, collar_w, collar_h), finish_trim.darkened(0.2), true)

	var tank_w: float = 34.0 * s
	var tank_h: float = 42.0 * s
	if tank_style == "cyclone":
		tank_w = 40.0 * s
		tank_h = 46.0 * s
	elif tank_style == "rda":
		tank_w = 42.0 * s
		tank_h = 36.0 * s
	elif tank_style == "cannon":
		tank_w = 50.0 * s
		tank_h = 52.0 * s
	elif tank_style == "nebulizer":
		tank_w = 48.0 * s
		tank_h = 54.0 * s

	var tank_rect := Rect2(origin.x - tank_w * 0.5, tank_base_y - tank_h, tank_w, tank_h)

	# Tank Glass / Chamber Body
	if tank_style == "nebulizer":
		# Crystal bulb tank with spinning vortex ring
		var bulb_c := Vector2(origin.x, tank_base_y - tank_h * 0.5)
		canvas.draw_circle(bulb_c, tank_w * 0.52, Color(juice_col.r, juice_col.g, juice_col.b, 0.42))
		canvas.draw_arc(bulb_c, tank_w * 0.52, 0.0, TAU, 28, finish_trim, 2.5 * s)
		# Spinning nebula ring
		var ring_ang: float = t * 2.4
		canvas.draw_arc(bulb_c, tank_w * 0.36, ring_ang, ring_ang + PI * 1.35, 18, Color(1.0, 1.0, 1.0, 0.85), 2.4 * s)
	else:
		# Glass cylinder + liquid juice level
		canvas.draw_rect(tank_rect, Color(0.10, 0.13, 0.20, 0.72), true)
		var juice_h: float = tank_h * (0.68 + 0.04 * sin(t * 2.5))
		var juice_rect := Rect2(tank_rect.position.x + 3.0 * s, tank_rect.end.y - juice_h, tank_w - 6.0 * s, juice_h - 3.0 * s)
		canvas.draw_rect(juice_rect, Color(juice_col.r, juice_col.g, juice_col.b, 0.76), true)
		# Meniscus sheen
		canvas.draw_line(
			Vector2(juice_rect.position.x, juice_rect.position.y),
			Vector2(juice_rect.end.x, juice_rect.position.y),
			Color(1.0, 1.0, 1.0, 0.75), 2.0 * s
		)
		# Glass reflection stripe
		canvas.draw_rect(
			Rect2(tank_rect.position.x + 5.0 * s, tank_rect.position.y + 4.0 * s, 4.0 * s, tank_h - 8.0 * s),
			Color(1.0, 1.0, 1.0, 0.28),
			true
		)
		# Metal top/bottom caps
		canvas.draw_rect(Rect2(tank_rect.position.x - 2.0 * s, tank_rect.position.y, tank_w + 4.0 * s, 7.0 * s), finish_trim, true)
		canvas.draw_rect(Rect2(tank_rect.position.x - 2.0 * s, tank_rect.end.y - 7.0 * s, tank_w + 4.0 * s, 7.0 * s), finish_trim, true)
		canvas.draw_rect(tank_rect, finish_trim, false, 1.8 * s)

	# Quad-Stack extra side pipes
	if tank_style == "cannon":
		for side in [-1.0, 1.0]:
			var px: float = origin.x + side * (tank_w * 0.5 + 4.0 * s)
			canvas.draw_line(
				Vector2(px, tank_rect.end.y - 4.0 * s),
				Vector2(px, tank_rect.position.y - 8.0 * s),
				finish_trim, 5.0 * s
			)

	# Inner Chimney + Glowing Heating Coil!
	var coil_y: float = tank_base_y - tank_h * 0.42
	var glow_strength: float = clampf(heat * 1.15 + (0.45 if firing else 0.0), 0.0, 1.0)
	if glow_strength > 0.05:
		var coil_col := Color(1.0, lerpf(0.55, 0.20, heat), 0.08, glow_strength)
		canvas.draw_circle(Vector2(origin.x, coil_y), (11.0 + glow_strength * 8.0) * s, Color(coil_col.r, coil_col.g, coil_col.b, glow_strength * 0.42))
		for ci in range(-2, 3):
			canvas.draw_line(
				Vector2(origin.x - 7.0 * s, coil_y + float(ci) * 3.0 * s),
				Vector2(origin.x + 7.0 * s, coil_y + float(ci) * 3.0 * s + 1.5 * s),
				coil_col, 2.2 * s
			)

	# Airflow control slot (visually widens/narrows with airflow tuning!)
	var slot_w: float = lerpf(4.0, 18.0, airflow) * s
	canvas.draw_rect(
		Rect2(origin.x - slot_w * 0.5, tank_base_y - 5.5 * s, slot_w, 3.6 * s),
		Color(0.05, 0.06, 0.10),
		true
	)

	# --- 3. DRIP TIP / MOUTHPIECE ---
	var tip_base_y: float = tank_rect.position.y
	var tip_h: float = 22.0 * s
	var tip_w: float = 14.0 * s
	if tip_style == "std":
		canvas.draw_rect(Rect2(origin.x - tip_w * 0.5, tip_base_y - tip_h, tip_w, tip_h), Color(0.14, 0.15, 0.20), true)
	elif tip_style == "wide":
		tip_w = 22.0 * s
		tip_h = 20.0 * s
		canvas.draw_rect(Rect2(origin.x - tip_w * 0.5, tip_base_y - tip_h, tip_w, tip_h), accent_col.lerp(juice_col, 0.5), true)
		canvas.draw_rect(Rect2(origin.x - tip_w * 0.5, tip_base_y - tip_h, tip_w, tip_h), finish_trim, false, 1.5 * s)
	elif tip_style == "trumpet":
		tip_h = 26.0 * s
		var pts := PackedVector2Array([
			Vector2(origin.x - 8.0 * s, tip_base_y),
			Vector2(origin.x + 8.0 * s, tip_base_y),
			Vector2(origin.x + 15.0 * s, tip_base_y - tip_h),
			Vector2(origin.x - 15.0 * s, tip_base_y - tip_h),
		])
		canvas.draw_colored_polygon(pts, Color(0.92, 0.72, 0.26))
	elif tip_style == "vortex":
		tip_h = 28.0 * s
		var pts := PackedVector2Array([
			Vector2(origin.x - 11.0 * s, tip_base_y),
			Vector2(origin.x + 11.0 * s, tip_base_y),
			Vector2(origin.x + 14.0 * s, tip_base_y - tip_h),
			Vector2(origin.x - 14.0 * s, tip_base_y - tip_h),
		])
		canvas.draw_colored_polygon(pts, Color(0.18, 0.24, 0.36))
		canvas.draw_line(Vector2(origin.x - 9.0 * s, tip_base_y - 4.0 * s), Vector2(origin.x + 10.0 * s, tip_base_y - 16.0 * s), accent_col, 2.2 * s)
		canvas.draw_line(Vector2(origin.x - 10.0 * s, tip_base_y - 14.0 * s), Vector2(origin.x + 11.0 * s, tip_base_y - 25.0 * s), accent_col, 2.2 * s)
	elif tip_style == "chalice":
		tip_h = 30.0 * s
		var pts := PackedVector2Array([
			Vector2(origin.x - 7.0 * s, tip_base_y),
			Vector2(origin.x + 7.0 * s, tip_base_y),
			Vector2(origin.x + 18.0 * s, tip_base_y - tip_h),
			Vector2(origin.x + 10.0 * s, tip_base_y - tip_h + 6.0 * s),
			Vector2(origin.x, tip_base_y - tip_h - 4.0 * s),
			Vector2(origin.x - 10.0 * s, tip_base_y - tip_h + 6.0 * s),
			Vector2(origin.x - 18.0 * s, tip_base_y - tip_h),
		])
		canvas.draw_colored_polygon(pts, Color(1.0, 0.84, 0.24))
		canvas.draw_circle(Vector2(origin.x, tip_base_y - tip_h + 7.0 * s), 3.6 * s, Color(1.0, 0.22, 0.55))
