class_name BulletIcon
extends Control
## Crisp procedural mini preview icon for each of the 6 weapon bullet types.

var bullet_id: StringName = &"pulse"
var locked: bool = false


func setup(bid: StringName, is_locked: bool = false) -> void:
	bullet_id = bid
	locked = is_locked
	queue_redraw()


func _draw() -> void:
	var def: Dictionary = GameState.get_bullet_def(bullet_id)
	var col: Color = def["color"]
	var core: Color = def["core"]
	if locked:
		col = col.darkened(0.55)
		col.a = 0.72
		core = Color("#9FB2D6")

	var c: Vector2 = size * 0.5
	var rad: float = minf(size.x, size.y) * 0.46
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0A1022"), true)
	draw_circle(c, rad * 0.92, Color(col.r, col.g, col.b, 0.14))

	match bullet_id:
		&"pulse":
			for ox in [-5.0, 5.0]:
				draw_line(c + Vector2(ox, rad * 0.65), c + Vector2(ox, -rad * 0.68), col, 4.0, true)
				draw_line(c + Vector2(ox, rad * 0.45), c + Vector2(ox, -rad * 0.55), core, 1.7, true)
		&"spread":
			var origin := c + Vector2(0.0, rad * 0.55)
			for a in [-0.48, 0.0, 0.48]:
				var dir := Vector2.UP.rotated(a)
				var tip := origin + dir * (rad * 1.15)
				draw_line(origin + dir * 4.0, tip, Color(col.r, col.g, col.b, 0.45), 2.0, true)
				draw_circle(tip, 3.6, col)
				draw_circle(tip, 1.5, core)
		&"railgun":
			draw_line(c + Vector2(-rad * 0.65, rad * 0.65), c + Vector2(rad * 0.68, -rad * 0.68), Color(col.r, col.g, col.b, 0.35), 9.0, true)
			draw_line(c + Vector2(-rad * 0.65, rad * 0.65), c + Vector2(rad * 0.68, -rad * 0.68), col, 4.2, true)
			draw_line(c + Vector2(-rad * 0.55, rad * 0.55), c + Vector2(rad * 0.60, -rad * 0.60), core, 1.8, true)
			draw_arc(c, rad * 0.38, 0.0, TAU, 16, col, 1.5, true)
		&"nova":
			draw_arc(c, rad * 0.72, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.55), 2.0, true)
			draw_circle(c, rad * 0.46, col)
			draw_circle(c, rad * 0.22, core)
		&"missile":
			for pair in [[Vector2(-6.0, 4.0), -0.22], [Vector2(6.0, -2.0), 0.16]]:
				var p: Vector2 = c + pair[0]
				var fwd := Vector2.UP.rotated(pair[1])
				var side := Vector2(-fwd.y, fwd.x)
				draw_line(p - fwd * 4.0, p - fwd * 12.0, Color(1.0, 0.85, 0.45, 0.65), 2.4, true)
				var poly := PackedVector2Array([
					p + fwd * 8.0,
					p + side * 4.2 - fwd * 4.0,
					p - fwd * 2.5,
					p - side * 4.2 - fwd * 4.0,
				])
				draw_colored_polygon(poly, col)
				draw_circle(p + fwd * 2.0, 1.6, core)
		&"tesla":
			var pts := PackedVector2Array([
				c + Vector2(-rad * 0.62, rad * 0.62),
				c + Vector2(-rad * 0.15, rad * 0.08),
				c + Vector2(rad * 0.18, rad * 0.22),
				c + Vector2(rad * 0.02, -rad * 0.22),
				c + Vector2(rad * 0.62, -rad * 0.65),
			])
			draw_polyline(pts, Color(col.r, col.g, col.b, 0.40), 7.0, true)
			draw_polyline(pts, col, 3.0, true)
			draw_polyline(pts, core, 1.3, true)
			draw_circle(pts[0], 2.8, col)
			draw_circle(pts[pts.size() - 1], 3.2, core)

	if locked:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.05, 0.11, 0.42), true)
