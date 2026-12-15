class_name CardVisual
extends Control
## Procedural illuminated tarot-style sigil icon drawn inside each Buff Card.

var sigil: String = "spark"
var accent: Color = Color("#F5C249")
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(sigil_name: String, tint: Color) -> void:
	sigil = sigil_name
	accent = tint
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.42
	var glow := Color(accent.r, accent.g, accent.b, 0.16)
	var hi := accent.lightened(0.35)

	# Medallion frame
	draw_circle(c, r * 1.12, glow)
	draw_arc(c, r * 1.02, 0.0, TAU, 28, Color(accent.r, accent.g, accent.b, 0.55), 1.6, true)

	match sigil:
		"spark":
			var pts := PackedVector2Array([
				c + Vector2(0, -r), c + Vector2(r * 0.28, -r * 0.28),
				c + Vector2(r, 0), c + Vector2(r * 0.28, r * 0.28),
				c + Vector2(0, r), c + Vector2(-r * 0.28, r * 0.28),
				c + Vector2(-r, 0), c + Vector2(-r * 0.28, -r * 0.28),
			])
			draw_colored_polygon(pts, accent)
			draw_circle(c, r * 0.24, hi)
		"shield":
			var pts := PackedVector2Array([
				c + Vector2(0, -r * 0.92),
				c + Vector2(r * 0.78, -r * 0.52),
				c + Vector2(r * 0.66, r * 0.28),
				c + Vector2(0, r * 0.95),
				c + Vector2(-r * 0.66, r * 0.28),
				c + Vector2(-r * 0.78, -r * 0.52),
			])
			draw_colored_polygon(pts, accent.darkened(0.2))
			draw_polyline(pts, hi, 2.0, true)
			draw_line(c + Vector2(0, -r * 0.65), c + Vector2(0, r * 0.65), hi, 1.8, true)
		"drop":
			var pts := PackedVector2Array([
				c + Vector2(0, -r * 0.95),
				c + Vector2(r * 0.68, r * 0.12),
				c + Vector2(r * 0.45, r * 0.78),
				c + Vector2(0, r * 0.92),
				c + Vector2(-r * 0.45, r * 0.78),
				c + Vector2(-r * 0.68, r * 0.12),
			])
			draw_colored_polygon(pts, accent)
			draw_circle(c + Vector2(-r * 0.2, r * 0.15), r * 0.18, hi)
		"dice":
			var box := Rect2(c - Vector2(r * 0.68, r * 0.68), Vector2(r * 1.36, r * 1.36))
			draw_rect(box, accent.darkened(0.25), true)
			draw_rect(box, hi, false, 2.0)
			for p in [Vector2(-0.34, -0.34), Vector2(0.34, -0.34), Vector2(0.0, 0.0), Vector2(-0.34, 0.34), Vector2(0.34, 0.34)]:
				draw_circle(c + p * r, r * 0.13, hi)
		"chain":
			draw_arc(c + Vector2(-r * 0.28, 0), r * 0.42, 0.0, TAU, 20, hi, 2.6, true)
			draw_arc(c + Vector2(r * 0.28, 0), r * 0.42, 0.0, TAU, 20, accent, 2.6, true)
		"eye":
			var top_pts := PackedVector2Array()
			var bot_pts := PackedVector2Array()
			for i in range(9):
				var t := float(i) / 8.0
				var x := lerpf(-r * 0.92, r * 0.92, t)
				var y := sin(t * PI) * r * 0.56
				top_pts.append(c + Vector2(x, -y))
				bot_pts.append(c + Vector2(x, y))
			draw_polyline(top_pts, hi, 2.2, true)
			draw_polyline(bot_pts, hi, 2.2, true)
			draw_circle(c, r * 0.36, accent)
			draw_circle(c, r * 0.16, Color(0.08, 0.04, 0.12))
			draw_circle(c + Vector2(-r * 0.1, -r * 0.1), r * 0.08, Color.WHITE)
		"coin":
			draw_circle(c, r * 0.82, accent)
			draw_arc(c, r * 0.62, 0.0, TAU, 24, hi, 1.8, true)
			draw_line(c + Vector2(-r * 0.26, -r * 0.18), c + Vector2(r * 0.26, -r * 0.18), Color(0.2, 0.12, 0.04), 2.2, true)
			draw_line(c + Vector2(0, -r * 0.40), c + Vector2(0, r * 0.40), Color(0.2, 0.12, 0.04), 2.2, true)
		"flame":
			var pts := PackedVector2Array([
				c + Vector2(0, -r * 0.98),
				c + Vector2(r * 0.62, -r * 0.08),
				c + Vector2(r * 0.52, r * 0.72),
				c + Vector2(0, r * 0.92),
				c + Vector2(-r * 0.52, r * 0.72),
				c + Vector2(-r * 0.62, -r * 0.08),
			])
			draw_colored_polygon(pts, accent)
			var inner := PackedVector2Array([
				c + Vector2(0, -r * 0.36),
				c + Vector2(r * 0.28, r * 0.38),
				c + Vector2(0, r * 0.68),
				c + Vector2(-r * 0.28, r * 0.38),
			])
			draw_colored_polygon(inner, Color("#FFE278"))
		"anvil":
			var pts := PackedVector2Array([
				c + Vector2(-r * 0.88, -r * 0.34),
				c + Vector2(r * 0.78, -r * 0.34),
				c + Vector2(r * 0.56, r * 0.18),
				c + Vector2(r * 0.76, r * 0.68),
				c + Vector2(-r * 0.76, r * 0.68),
				c + Vector2(-r * 0.48, r * 0.18),
			])
			draw_colored_polygon(pts, accent)
			draw_polyline(pts, hi, 1.8, true)
		"split":
			draw_line(c + Vector2(-r * 0.75, 0), c, hi, 2.4, true)
			draw_line(c, c + Vector2(r * 0.72, -r * 0.58), accent, 2.4, true)
			draw_line(c, c + Vector2(r * 0.72, r * 0.58), accent, 2.4, true)
			draw_circle(c + Vector2(r * 0.72, -r * 0.58), r * 0.18, hi)
			draw_circle(c + Vector2(r * 0.72, r * 0.58), r * 0.18, hi)
		"crown":
			var pts := PackedVector2Array([
				c + Vector2(-r * 0.82, r * 0.56),
				c + Vector2(-r * 0.86, -r * 0.36),
				c + Vector2(-r * 0.34, r * 0.05),
				c + Vector2(0, -r * 0.74),
				c + Vector2(r * 0.34, r * 0.05),
				c + Vector2(r * 0.86, -r * 0.36),
				c + Vector2(r * 0.82, r * 0.56),
			])
			draw_colored_polygon(pts, accent)
			draw_polyline(pts, hi, 1.8, true)
		"keys":
			draw_circle(c + Vector2(-r * 0.38, -r * 0.24), r * 0.28, accent)
			draw_line(c + Vector2(-r * 0.12, -r * 0.24), c + Vector2(r * 0.76, -r * 0.24), accent, 2.5, true)
			draw_circle(c + Vector2(-r * 0.38, r * 0.30), r * 0.28, hi)
			draw_line(c + Vector2(-r * 0.12, r * 0.30), c + Vector2(r * 0.76, r * 0.30), hi, 2.5, true)
		"mirror":
			draw_arc(c + Vector2(-r * 0.24, 0), r * 0.55, 0.0, TAU, 20, accent, 2.2, true)
			draw_arc(c + Vector2(r * 0.24, 0), r * 0.55, 0.0, TAU, 20, hi, 2.2, true)
		_:
			# Star
			var pts := PackedVector2Array()
			for i in range(10):
				var a := -PI * 0.5 + float(i) * TAU / 10.0
				var rad := r * 0.92 if (i % 2 == 0) else r * 0.42
				pts.append(c + Vector2(cos(a), sin(a)) * rad)
			draw_colored_polygon(pts, accent)
			draw_circle(c, r * 0.26, hi)
