class_name ShapeBuilder
extends RefCounted

const CANVAS_W := 800.0
const CANVAS_H := 600.0
static var _frame_poly_cache := PackedVector2Array()


static func _get_frame_poly() -> PackedVector2Array:
	if _frame_poly_cache.is_empty():
		_frame_poly_cache = PackedVector2Array([
			Vector2(0.0, 0.0),
			Vector2(800.0, 0.0),
			Vector2(800.0, 600.0),
			Vector2(0.0, 600.0),
		])
	return _frame_poly_cache


static func add_region(regions: Array, label: String, poly: PackedVector2Array, hint_color: Color, clip_to_frame: bool = true) -> void:
	if poly.size() < 3:
		return
	var final_poly: PackedVector2Array = poly
	if clip_to_frame:
		var clipped := Geometry2D.intersect_polygons(poly, _get_frame_poly())
		if clipped.is_empty():
			return
		# Pick the largest non-hole polygon piece
		var best_area := -1.0
		var best_poly := PackedVector2Array()
		for p in clipped:
			if Geometry2D.is_polygon_clockwise(p):
				continue
			var a := polygon_area(p)
			if a > best_area:
				best_area = a
				best_poly = p
		if best_poly.size() < 3:
			# Fallback if clockwise winding
			for p in clipped:
				var a := absf(signed_area(p))
				if a > best_area:
					best_area = a
					best_poly = p
		if best_poly.size() < 3 or best_area < 30.0:
			return
		final_poly = best_poly
	var area := absf(signed_area(final_poly))
	if area < 30.0:
		return
	regions.append({
		"id": regions.size(),
		"name": label,
		"poly": final_poly,
		"hint_color": hint_color,
		"centroid": polygon_centroid(final_poly),
		"anchor": polygon_centroid(final_poly),
		"area": area,
	})


static func signed_area(poly: PackedVector2Array) -> float:
	var n := poly.size()
	if n < 3:
		return 0.0
	var a := 0.0
	for i in range(n):
		var p1 := poly[i]
		var p2 := poly[(i + 1) % n]
		a += p1.x * p2.y - p2.x * p1.y
	return a * 0.5


static func polygon_area(poly: PackedVector2Array) -> float:
	return absf(signed_area(poly))


static func polygon_centroid(poly: PackedVector2Array) -> Vector2:
	var n := poly.size()
	if n == 0:
		return Vector2.ZERO
	var a := 0.0
	var cx := 0.0
	var cy := 0.0
	for i in range(n):
		var p1 := poly[i]
		var p2 := poly[(i + 1) % n]
		var cross := p1.x * p2.y - p2.x * p1.y
		a += cross
		cx += (p1.x + p2.x) * cross
		cy += (p1.y + p2.y) * cross
	if absf(a) < 0.001:
		var s := Vector2.ZERO
		for p in poly:
			s += p
		return s / float(n)
	a *= 3.0
	return Vector2(cx / a, cy / a)


static func rect(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(x, y),
		Vector2(x + w, y),
		Vector2(x + w, y + h),
		Vector2(x, y + h),
	])


static func rounded_rect(x: float, y: float, w: float, h: float, r: float, segs: int = 5) -> PackedVector2Array:
	r = minf(r, minf(w * 0.45, h * 0.45))
	var pts := PackedVector2Array()
	var corners := [
		[Vector2(x + w - r, y + r), -PI * 0.5, 0.0],
		[Vector2(x + w - r, y + h - r), 0.0, PI * 0.5],
		[Vector2(x + r, y + h - r), PI * 0.5, PI],
		[Vector2(x + r, y + r), PI, PI * 1.5],
	]
	for c in corners:
		var center: Vector2 = c[0]
		var a0: float = c[1]
		var a1: float = c[2]
		for i in range(segs + 1):
			var t := float(i) / float(segs)
			var ang := lerpf(a0, a1, t)
			pts.append(center + Vector2(cos(ang), sin(ang)) * r)
	return pts


static func circle(cx: float, cy: float, r: float, segs: int = 28) -> PackedVector2Array:
	return ellipse(cx, cy, r, r, 0.0, segs)


static func ellipse(cx: float, cy: float, rx: float, ry: float, rot: float = 0.0, segs: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var ca := cos(rot)
	var sa := sin(rot)
	for i in range(segs):
		var ang := TAU * float(i) / float(segs)
		var lx := cos(ang) * rx
		var ly := sin(ang) * ry
		pts.append(Vector2(cx + lx * ca - ly * sa, cy + lx * sa + ly * ca))
	return pts


static func regular_poly(cx: float, cy: float, r: float, sides: int, rot: float = -PI * 0.5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(sides):
		var ang := rot + TAU * float(i) / float(sides)
		pts.append(Vector2(cx + cos(ang) * r, cy + sin(ang) * r))
	return pts


static func star(cx: float, cy: float, r_outer: float, r_inner: float, points: int = 5, rot: float = -PI * 0.5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var total := points * 2
	for i in range(total):
		var ang := rot + TAU * float(i) / float(total)
		var r := r_outer if (i % 2 == 0) else r_inner
		pts.append(Vector2(cx + cos(ang) * r, cy + sin(ang) * r))
	return pts


static func crescent(cx: float, cy: float, r: float, cut_dx: float = 0.36, cut_dy: float = -0.10, segs: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var start_a := -PI * 0.62
	var end_a := PI * 0.68
	for i in range(segs + 1):
		var ang := lerpf(start_a, end_a, float(i) / float(segs))
		pts.append(Vector2(cx + cos(ang) * r, cy + sin(ang) * r))
	var r2 := r * 0.80
	var icx := cx + r * cut_dx
	var icy := cy + r * cut_dy
	for i in range(segs, -1, -1):
		var ang := lerpf(start_a + 0.14, end_a - 0.14, float(i) / float(segs))
		pts.append(Vector2(icx + cos(ang) * r2, icy + sin(ang) * r2))
	return pts


static func ring_wedge(cx: float, cy: float, r_in: float, r_out: float, a0: float, a1: float, segs: int = 10) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segs + 1):
		var ang := lerpf(a0, a1, float(i) / float(segs))
		pts.append(Vector2(cx + cos(ang) * r_out, cy + sin(ang) * r_out))
	if r_in <= 0.5:
		pts.append(Vector2(cx, cy))
	else:
		for i in range(segs, -1, -1):
			var ang := lerpf(a0, a1, float(i) / float(segs))
			pts.append(Vector2(cx + cos(ang) * r_in, cy + sin(ang) * r_in))
	return pts


static func rainbow_arc(cx: float, cy: float, r_in: float, r_out: float, a0: float = PI, a1: float = TAU, segs: int = 34) -> PackedVector2Array:
	return ring_wedge(cx, cy, r_in, r_out, a0, a1, segs)


static func sun_ray(cx: float, cy: float, r_in: float, r_out: float, angle: float, half_w_in: float = 0.08, half_w_out: float = 0.03) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(cx + cos(angle - half_w_in) * r_in, cy + sin(angle - half_w_in) * r_in),
		Vector2(cx + cos(angle - half_w_out) * r_out, cy + sin(angle - half_w_out) * r_out),
		Vector2(cx + cos(angle + half_w_out) * r_out, cy + sin(angle + half_w_out) * r_out),
		Vector2(cx + cos(angle + half_w_in) * r_in, cy + sin(angle + half_w_in) * r_in),
	])


static func hill(y_edge: float, y_peak: float, peak_x: float, x0: float = -10.0, x1: float = 810.0, spread: float = 340.0, bot_y: float = 610.0, segs: int = 32) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segs + 1):
		var x := lerpf(x0, x1, float(i) / float(segs))
		var d := (x - peak_x) / maxf(spread, 1.0)
		var bump := exp(-d * d * 1.45)
		var y := lerpf(y_edge, y_peak, bump)
		pts.append(Vector2(x, y))
	pts.append(Vector2(x1, bot_y))
	pts.append(Vector2(x0, bot_y))
	return pts


static func wave_band(
	y_top: float,
	y_bot: float,
	amp_t: float = 14.0,
	freq_t: float = 2.0,
	phase_t: float = 0.0,
	amp_b: float = 14.0,
	freq_b: float = 2.0,
	phase_b: float = 0.6,
	x0: float = -10.0,
	x1: float = 810.0,
	segs: int = 34
) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segs + 1):
		var u := float(i) / float(segs)
		var x := lerpf(x0, x1, u)
		var yt := y_top + sin(u * TAU * freq_t + phase_t) * amp_t
		pts.append(Vector2(x, yt))
	for i in range(segs, -1, -1):
		var u := float(i) / float(segs)
		var x := lerpf(x0, x1, u)
		var yb := y_bot + sin(u * TAU * freq_b + phase_b) * amp_b
		pts.append(Vector2(x, yb))
	return pts


static func winding_ribbon(
	x_top: float,
	y_top: float,
	w_top: float,
	x_bot: float,
	y_bot: float,
	w_bot: float,
	sway: float = 75.0,
	cycles: float = 1.0,
	segs: int = 28
) -> PackedVector2Array:
	var left_pts := PackedVector2Array()
	var right_pts := PackedVector2Array()
	for i in range(segs + 1):
		var u := float(i) / float(segs)
		var y := lerpf(y_top, y_bot, u)
		var cx := lerpf(x_top, x_bot, u) + sin(u * TAU * cycles) * sway * (0.35 + 0.65 * u)
		var hw := lerpf(w_top, w_bot, pow(u, 1.25)) * 0.5
		left_pts.append(Vector2(cx - hw, y))
		right_pts.append(Vector2(cx + hw, y))
	var pts := PackedVector2Array()
	for p in left_pts:
		pts.append(p)
	for i in range(right_pts.size() - 1, -1, -1):
		pts.append(right_pts[i])
	return pts


static func cloud(cx: float, cy: float, sx: float = 1.0, sy: float = 1.0) -> PackedVector2Array:
	# Smooth puffy 4-bump cloud with flat cozy underside
	var base := [
		Vector2(-78, 16), Vector2(-84, 2), Vector2(-72, -16), Vector2(-52, -20),
		Vector2(-44, -38), Vector2(-22, -48), Vector2(0, -40),
		Vector2(14, -52), Vector2(38, -46), Vector2(52, -26),
		Vector2(72, -20), Vector2(84, -4), Vector2(78, 16),
		Vector2(45, 20), Vector2(0, 19), Vector2(-45, 20),
	]
	return _smooth_closed(base, cx, cy, sx, sy, 2)


static func _smooth_closed(raw: Array, cx: float, cy: float, sx: float, sy: float, iters: int = 2) -> PackedVector2Array:
	var pts: Array[Vector2] = []
	for v in raw:
		pts.append(Vector2(cx + (v as Vector2).x * sx, cy + (v as Vector2).y * sy))
	for _it in range(iters):
		var next_pts: Array[Vector2] = []
		var n := pts.size()
		for i in range(n):
			var p0 := pts[i]
			var p1 := pts[(i + 1) % n]
			next_pts.append(p0.lerp(p1, 0.25))
			next_pts.append(p0.lerp(p1, 0.75))
		pts = next_pts
	return PackedVector2Array(pts)


static func mountain(base_l: float, base_r: float, peak_x: float, peak_y: float, base_y: float = 605.0, ridge_offset: float = 0.0) -> PackedVector2Array:
	if absf(ridge_offset) < 0.5:
		return PackedVector2Array([
			Vector2(base_l, base_y),
			Vector2(lerpf(base_l, peak_x, 0.55), lerpf(base_y, peak_y, 0.56)),
			Vector2(peak_x, peak_y),
			Vector2(lerpf(peak_x, base_r, 0.45), lerpf(peak_y, base_y, 0.44)),
			Vector2(base_r, base_y),
		])
	return PackedVector2Array([
		Vector2(base_l, base_y),
		Vector2(peak_x, peak_y),
		Vector2(peak_x + ridge_offset, lerpf(peak_y, base_y, 0.52)),
		Vector2(base_r, base_y),
	])


static func mountain_snowcap(base_l: float, base_r: float, peak_x: float, peak_y: float, base_y: float, drop: float = 0.34) -> PackedVector2Array:
	var lx := lerpf(peak_x, base_l, drop)
	var ly := lerpf(peak_y, base_y, drop)
	var rx := lerpf(peak_x, base_r, drop)
	var ry := lerpf(peak_y, base_y, drop)
	return PackedVector2Array([
		Vector2(peak_x, peak_y),
		Vector2(rx, ry),
		Vector2(lerpf(rx, lx, 0.28), ry - 10.0),
		Vector2(lerpf(rx, lx, 0.52), ry + 11.0),
		Vector2(lerpf(rx, lx, 0.75), ly - 9.0),
		Vector2(lx, ly),
	])


static func pine_tier(cx: float, top_y: float, w: float, h: float) -> PackedVector2Array:
	var hw := w * 0.5
	return PackedVector2Array([
		Vector2(cx, top_y),
		Vector2(cx + hw * 0.58, top_y + h * 0.52),
		Vector2(cx + hw, top_y + h),
		Vector2(cx + hw * 0.35, top_y + h - 5.0),
		Vector2(cx, top_y + h + 4.0),
		Vector2(cx - hw * 0.35, top_y + h - 5.0),
		Vector2(cx - hw, top_y + h),
		Vector2(cx - hw * 0.58, top_y + h * 0.52),
	])


static func trunk(cx: float, bot_y: float, top_y: float, w_bot: float, w_top: float, lean: float = 0.0) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(cx - w_bot * 0.5, bot_y),
		Vector2(cx + lean - w_top * 0.5, top_y),
		Vector2(cx + lean + w_top * 0.5, top_y),
		Vector2(cx + w_bot * 0.5, bot_y),
	])


static func canopy(cx: float, cy: float, rx: float, ry: float, lobes: int = 7, amp: float = 0.14, phase: float = 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var segs := lobes * 8
	for i in range(segs):
		var ang := TAU * float(i) / float(segs)
		var bump := 1.0 + amp * sin(ang * float(lobes) + phase)
		pts.append(Vector2(cx + cos(ang) * rx * bump, cy + sin(ang) * ry * bump))
	return pts


static func petal(cx: float, cy: float, length: float, width: float, angle: float, segs: int = 12) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var dir := Vector2(cos(angle), sin(angle))
	var perp := Vector2(-dir.y, dir.x)
	for i in range(segs + 1):
		var u := float(i) / float(segs)
		var profile := sin(u * PI) * pow(1.0 - u * 0.18, 0.65)
		pts.append(Vector2(cx, cy) + dir * (u * length) + perp * (profile * width * 0.5))
	for i in range(segs - 1, 0, -1):
		var u := float(i) / float(segs)
		var profile := sin(u * PI) * pow(1.0 - u * 0.18, 0.65)
		pts.append(Vector2(cx, cy) + dir * (u * length) - perp * (profile * width * 0.5))
	return pts


static func leaf(p0: Vector2, p1: Vector2, width: float) -> PackedVector2Array:
	var d := p1 - p0
	return petal(p0.x, p0.y, d.length(), width, d.angle(), 10)


static func tulip_cup(cx: float, cy: float, w: float, h: float) -> PackedVector2Array:
	var hw := w * 0.5
	var hh := h * 0.5
	return PackedVector2Array([
		Vector2(cx - hw * 0.55, cy + hh),
		Vector2(cx - hw, cy + hh * 0.15),
		Vector2(cx - hw * 0.92, cy - hh * 0.85),
		Vector2(cx - hw * 0.40, cy - hh * 0.35),
		Vector2(cx, cy - hh),
		Vector2(cx + hw * 0.40, cy - hh * 0.35),
		Vector2(cx + hw * 0.92, cy - hh * 0.85),
		Vector2(cx + hw, cy + hh * 0.15),
		Vector2(cx + hw * 0.55, cy + hh),
		Vector2(cx, cy + hh * 1.10),
	])


static func mushroom_cap(cx: float, cy: float, rx: float, ry: float, segs: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segs + 1):
		var ang := lerpf(PI, TAU, float(i) / float(segs))
		pts.append(Vector2(cx + cos(ang) * rx, cy + sin(ang) * ry))
	pts.append(Vector2(cx + rx * 0.55, cy + ry * 0.14))
	pts.append(Vector2(cx, cy + ry * 0.18))
	pts.append(Vector2(cx - rx * 0.55, cy + ry * 0.14))
	return pts


static func rock(cx: float, cy: float, rx: float, ry: float, seed_val: float = 1.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 9
	for i in range(n):
		var ang := TAU * float(i) / float(n)
		var jitter := 0.86 + 0.18 * sin(ang * 3.0 + seed_val * 2.3)
		var r_y := ry * (0.72 if sin(ang) > 0.2 else 1.0)
		pts.append(Vector2(cx + cos(ang) * rx * jitter, cy + sin(ang) * r_y * jitter))
	return pts


static func boat_hull(cx: float, cy: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(cx - w * 0.50, cy - h * 0.40),
		Vector2(cx + w * 0.50, cy - h * 0.40),
		Vector2(cx + w * 0.36, cy + h * 0.50),
		Vector2(cx - w * 0.36, cy + h * 0.50),
	])


static func sail(mast_x: float, top_y: float, bot_y: float, tip_x: float, bulge: float = 18.0) -> PackedVector2Array:
	var mid_x := lerpf(mast_x, tip_x, 0.55) + bulge
	var mid_y := lerpf(top_y, bot_y, 0.55)
	return PackedVector2Array([
		Vector2(mast_x, top_y),
		Vector2(mid_x, mid_y),
		Vector2(tip_x, bot_y),
		Vector2(mast_x, bot_y),
	])


static func lily_pad(cx: float, cy: float, rx: float, ry: float, notch_angle: float = 0.25, segs: int = 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.append(Vector2(cx, cy))
	var gap := 0.28
	for i in range(segs + 1):
		var ang := lerpf(notch_angle + gap, notch_angle + TAU - gap, float(i) / float(segs))
		pts.append(Vector2(cx + cos(ang) * rx, cy + sin(ang) * ry))
	return pts


static func fish_body(cx: float, cy: float, rx: float, ry: float, dir: float = 1.0, segs: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segs):
		var ang := TAU * float(i) / float(segs)
		var x := cos(ang) * rx * dir
		var taper := 0.72 + 0.28 * cos(ang * 0.5)
		var y := sin(ang) * ry * taper
		pts.append(Vector2(cx + x, cy + y))
	return pts


static func fish_tail(tip_x: float, cy: float, w: float, h: float, dir: float = 1.0) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(tip_x, cy),
		Vector2(tip_x - w * dir, cy - h * 0.55),
		Vector2(tip_x - w * 0.72 * dir, cy),
		Vector2(tip_x - w * dir, cy + h * 0.55),
	])


static func butterfly_wing(cx: float, cy: float, rx: float, ry: float, side: float = 1.0, upper: bool = true) -> PackedVector2Array:
	var raw: Array
	if upper:
		raw = [
			Vector2(0, 6), Vector2(0.18 * rx, -0.62 * ry), Vector2(0.68 * rx, -0.95 * ry),
			Vector2(1.02 * rx, -0.58 * ry), Vector2(0.95 * rx, 0.02 * ry),
			Vector2(0.55 * rx, 0.22 * ry), Vector2(0.08 * rx, 0.16 * ry),
		]
	else:
		raw = [
			Vector2(0, 0), Vector2(0.55 * rx, 0.04 * ry), Vector2(0.86 * rx, 0.36 * ry),
			Vector2(0.68 * rx, 0.88 * ry), Vector2(0.26 * rx, 0.96 * ry),
			Vector2(0.04 * rx, 0.55 * ry),
		]
	var mirrored: Array = []
	for v in raw:
		mirrored.append(Vector2((v as Vector2).x * side, (v as Vector2).y))
	return _smooth_closed(mirrored, cx, cy, 1.0, 1.0, 2)


static func maple_leaf(cx: float, cy: float, scale: float = 1.0, rot: float = 0.0) -> PackedVector2Array:
	var raw := [
		Vector2(0, 48), Vector2(-14, 42), Vector2(-58, 48), Vector2(-46, 22),
		Vector2(-86, 8), Vector2(-60, -8), Vector2(-72, -34), Vector2(-36, -24),
		Vector2(-24, -56), Vector2(-12, -46), Vector2(0, -86), Vector2(12, -46),
		Vector2(24, -56), Vector2(36, -24), Vector2(72, -34), Vector2(60, -8),
		Vector2(86, 8), Vector2(46, 22), Vector2(58, 48), Vector2(14, 42),
	]
	var pts := PackedVector2Array()
	var ca := cos(rot)
	var sa := sin(rot)
	for v in raw:
		var p: Vector2 = (v as Vector2) * scale
		pts.append(Vector2(cx + p.x * ca - p.y * sa, cy + p.x * sa + p.y * ca))
	return pts


static func oak_leaf(cx: float, cy: float, length: float, width: float, angle: float = -PI * 0.5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var dir := Vector2(cos(angle), sin(angle))
	var perp := Vector2(-dir.y, dir.x)
	var steps := 24
	for i in range(steps + 1):
		var u := float(i) / float(steps)
		var env := sin(u * PI)
		var lobe := 0.72 + 0.34 * sin(u * PI * 7.0)
		pts.append(Vector2(cx, cy) + dir * (u * length) + perp * (env * lobe * width * 0.5))
	for i in range(steps - 1, 0, -1):
		var u := float(i) / float(steps)
		var env := sin(u * PI)
		var lobe := 0.72 + 0.34 * sin(u * PI * 7.0)
		pts.append(Vector2(cx, cy) + dir * (u * length) - perp * (env * lobe * width * 0.5))
	return pts


static func arch_dome(cx: float, bot_y: float, w: float, h: float, segs: int = 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var hw := w * 0.5
	var arch_h := minf(h * 0.52, hw)
	var spring_y := bot_y - h + arch_h
	pts.append(Vector2(cx - hw, bot_y))
	for i in range(segs + 1):
		var ang := lerpf(PI, TAU, float(i) / float(segs))
		pts.append(Vector2(cx + cos(ang) * hw, spring_y + sin(ang) * arch_h))
	pts.append(Vector2(cx + hw, bot_y))
	return pts


static func trapezoid(cx: float, top_y: float, bot_y: float, w_top: float, w_bot: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(cx - w_top * 0.5, top_y),
		Vector2(cx + w_top * 0.5, top_y),
		Vector2(cx + w_bot * 0.5, bot_y),
		Vector2(cx - w_bot * 0.5, bot_y),
	])


static func diamond(cx: float, cy: float, rx: float, ry: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(cx, cy - ry),
		Vector2(cx + rx, cy),
		Vector2(cx, cy + ry),
		Vector2(cx - rx, cy),
	])


static func curved_stalk(p0: Vector2, p1: Vector2, bend: float, w0: float, w1: float, segs: int = 12) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var d := p1 - p0
	var perp := Vector2(-d.y, d.x).normalized()
	for i in range(segs + 1):
		var u := float(i) / float(segs)
		var center := p0.lerp(p1, u) + perp * (sin(u * PI) * bend)
		var hw := lerpf(w0, w1, u) * 0.5
		left.append(center - perp * hw)
		right.append(center + perp * hw)
	var pts := PackedVector2Array()
	for p in left:
		pts.append(p)
	for i in range(right.size() - 1, -1, -1):
		pts.append(right[i])
	return pts


static func grass_tuft(cx: float, bot_y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(cx - w * 0.45, bot_y),
		Vector2(cx - w * 0.55, bot_y - h * 0.72),
		Vector2(cx - w * 0.18, bot_y - h * 0.25),
		Vector2(cx, bot_y - h),
		Vector2(cx + w * 0.18, bot_y - h * 0.25),
		Vector2(cx + w * 0.55, bot_y - h * 0.72),
		Vector2(cx + w * 0.45, bot_y),
	])


static func hot_air_balloon(cx: float, cy: float, rx: float, ry: float, segs: int = 22) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segs):
		var ang := -PI * 0.5 + TAU * float(i) / float(segs)
		var sx := cos(ang)
		var sy := sin(ang)
		var pinch := 1.0 if sy < 0.15 else lerpf(1.0, 0.34, clampf((sy - 0.15) / 0.85, 0.0, 1.0))
		pts.append(Vector2(cx + sx * rx * pinch, cy + sy * ry))
	return pts
