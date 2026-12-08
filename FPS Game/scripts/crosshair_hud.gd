class_name CrosshairHud
extends Control
## Custom-drawn dynamic per-gun reticle with recoil bloom, hitmarker X (normal/crit/kill),
## reload radial arc, dash cooldown tick, Railgun scope hairlines, and directional damage arcs.

var reticle_style: String = "cross"
var reticle_color: Color = Color("#3CE8FF")
var bloom: float = 0.0
var reloading: bool = false
var reload_ratio: float = 0.0
var dash_ratio: float = 1.0
var scope_alpha: float = 0.0
var locked_cursor: bool = true

var _hit_timer: float = 0.0
var _hit_color: Color = Color.WHITE
var _hit_scale: float = 1.0
var _dmg_arcs: Array[Dictionary] = [] # {angle, timer, max_t, color}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func trigger_hitmarker(is_crit: bool, is_kill: bool) -> void:
	_hit_timer = 0.22 if is_kill else (0.16 if is_crit else 0.11)
	if is_kill:
		_hit_color = Color("#FF3B5C")
		_hit_scale = 1.45
	elif is_crit:
		_hit_color = Color("#FFD24A")
		_hit_scale = 1.25
	else:
		_hit_color = Color("#FFFFFF")
		_hit_scale = 1.0
	queue_redraw()


func add_damage_arc(angle_rad: float, blocked: bool = false) -> void:
	_dmg_arcs.append({
		"angle": angle_rad,
		"timer": 0.45 if blocked else 0.72,
		"max_t": 0.45 if blocked else 0.72,
		"color": Color("#88E8FF") if blocked else Color("#FF2644"),
	})
	queue_redraw()


func tick(delta: float, style: String, col: Color, p_bloom: float, p_reloading: bool, p_reload_ratio: float, p_dash_ratio: float, p_scope: float, p_locked: bool) -> void:
	reticle_style = style
	reticle_color = col
	bloom = p_bloom
	reloading = p_reloading
	reload_ratio = p_reload_ratio
	dash_ratio = p_dash_ratio
	scope_alpha = p_scope
	locked_cursor = p_locked

	if _hit_timer > 0.0:
		_hit_timer = maxf(0.0, _hit_timer - delta)
	var keep: Array[Dictionary] = []
	for a in _dmg_arcs:
		var t: float = float(a["timer"]) - delta
		if t > 0.0:
			a["timer"] = t
			keep.append(a)
	_dmg_arcs = keep
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var outline := Color(0.0, 0.0, 0.0, 0.72)
	var gap: float = 6.0 + bloom * 16.0

	# Rail Sniper full optic hairlines when zoomed in
	if scope_alpha > 0.08:
		var sa: float = scope_alpha * 0.85
		var hc := Color(0.26, 0.94, 1.0, sa)
		var rad: float = minf(size.x, size.y) * 0.435
		draw_line(Vector2(c.x - rad, c.y), Vector2(c.x - 14.0, c.y), hc, 1.4)
		draw_line(Vector2(c.x + 14.0, c.y), Vector2(c.x + rad, c.y), hc, 1.4)
		draw_line(Vector2(c.x, c.y - rad), Vector2(c.x, c.y - 14.0), hc, 1.4)
		draw_line(Vector2(c.x, c.y + 14.0), Vector2(c.x, c.y + rad), hc, 1.4)
		for i in range(1, 5):
			var off: float = float(i) * 42.0
			draw_line(Vector2(c.x - off, c.y - 5.0), Vector2(c.x - off, c.y + 5.0), hc, 1.2)
			draw_line(Vector2(c.x + off, c.y - 5.0), Vector2(c.x + off, c.y + 5.0), hc, 1.2)
			draw_line(Vector2(c.x - 5.0, c.y + off), Vector2(c.x + 5.0, c.y + off), hc, 1.2)
		draw_circle(c, 2.8, Color("#FF3B5C"))

	# Directional damage indicator arcs
	for a in _dmg_arcs:
		var t: float = float(a["timer"]) / maxf(0.01, float(a["max_t"]))
		var ang: float = float(a["angle"]) - PI * 0.5
		var dc: Color = a["color"] as Color
		dc.a = t * 0.88
		draw_arc(c, 74.0, ang - 0.36, ang + 0.36, 14, dc, 5.5, true)

	if not locked_cursor:
		return

	if reloading:
		draw_arc(c, 16.0, 0.0, TAU, 28, Color(0.0, 0.0, 0.0, 0.65), 4.0, true)
		draw_arc(c, 16.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(reload_ratio, 0.0, 1.0), 28, reticle_color, 2.6, true)
		draw_circle(c, 2.0, Color.WHITE)
		return

	var col := Color(reticle_color.r, reticle_color.g, reticle_color.b, 0.94)
	match reticle_style:
		"ring": # Scatter Shotgun
			var rr: float = 17.0 + bloom * 14.0
			draw_arc(c, rr, 0.0, TAU, 28, outline, 3.6, true)
			draw_arc(c, rr, 0.0, TAU, 28, col, 1.9, true)
			draw_circle(c, 2.1, col)
		"compact": # Vector SMG
			var ln: float = 6.5
			var g: float = 4.5 + bloom * 13.0
			_tick_line(c + Vector2(-g - ln, 0), c + Vector2(-g, 0), col, outline, 2.0)
			_tick_line(c + Vector2(g, 0), c + Vector2(g + ln, 0), col, outline, 2.0)
			_tick_line(c + Vector2(0, -g - ln), c + Vector2(0, -g), col, outline, 2.0)
			_tick_line(c + Vector2(0, g), c + Vector2(0, g + ln), col, outline, 2.0)
			draw_circle(c, 1.8, Color.WHITE)
		"diamond": # Plasma Rifle
			var d: float = 9.0 + bloom * 10.0
			var pts := PackedVector2Array([
				c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0), c + Vector2(0, -d)
			])
			draw_polyline(pts, outline, 3.4, true)
			draw_polyline(pts, col, 1.7, true)
			draw_circle(c, 2.0, Color.WHITE)
		"scope": # Rail Sniper (unscoped)
			if scope_alpha < 0.35:
				var g: float = 5.0 + bloom * 10.0
				_tick_line(c + Vector2(-g - 14.0, 0), c + Vector2(-g, 0), col, outline, 1.8)
				_tick_line(c + Vector2(g, 0), c + Vector2(g + 14.0, 0), col, outline, 1.8)
				_tick_line(c + Vector2(0, -g - 10.0), c + Vector2(0, -g), col, outline, 1.8)
				_tick_line(c + Vector2(0, g), c + Vector2(0, g + 10.0), col, outline, 1.8)
				draw_circle(c, 2.2, Color("#FF4769"))
		"tri": # Vulcan Minigun
			var r: float = 12.0 + bloom * 14.0
			for i in range(3):
				var ang: float = -PI * 0.5 + float(i) * TAU / 3.0
				var p0: Vector2 = c + Vector2(cos(ang), sin(ang)) * r
				var p1: Vector2 = c + Vector2(cos(ang), sin(ang)) * (r + 8.0)
				_tick_line(p0, p1, col, outline, 2.4)
			draw_circle(c, 2.0, Color.WHITE)
		"rocket": # Nova Launcher brackets
			var bx: float = 16.0 + bloom * 11.0
			var by: float = 12.0
			draw_polyline(PackedVector2Array([c + Vector2(-bx + 6, -by), c + Vector2(-bx, -by), c + Vector2(-bx, by), c + Vector2(-bx + 6, by)]), outline, 3.8, true)
			draw_polyline(PackedVector2Array([c + Vector2(-bx + 6, -by), c + Vector2(-bx, -by), c + Vector2(-bx, by), c + Vector2(-bx + 6, by)]), col, 2.1, true)
			draw_polyline(PackedVector2Array([c + Vector2(bx - 6, -by), c + Vector2(bx, -by), c + Vector2(bx, by), c + Vector2(bx - 6, by)]), outline, 3.8, true)
			draw_polyline(PackedVector2Array([c + Vector2(bx - 6, -by), c + Vector2(bx, -by), c + Vector2(bx, by), c + Vector2(bx - 6, by)]), col, 2.1, true)
			draw_circle(c, 2.6, col)
		_: # Pulse Pistol
			var ln: float = 8.0
			_tick_line(c + Vector2(-gap - ln, 0), c + Vector2(-gap, 0), col, outline, 2.0)
			_tick_line(c + Vector2(gap, 0), c + Vector2(gap + ln, 0), col, outline, 2.0)
			_tick_line(c + Vector2(0, -gap - ln), c + Vector2(0, -gap), col, outline, 2.0)
			_tick_line(c + Vector2(0, gap), c + Vector2(0, gap + ln), col, outline, 2.0)
			draw_circle(c, 2.0, Color.WHITE)

	# Subtle bottom dash cooldown arc (only visible while recharging)
	if dash_ratio < 0.995:
		var span: float = 0.72
		draw_arc(c, 28.0, PI * 0.5 - span, PI * 0.5 + span, 14, Color(0.0, 0.0, 0.0, 0.55), 3.0, true)
		draw_arc(c, 28.0, PI * 0.5 - span, PI * 0.5 - span + span * 2.0 * dash_ratio, 14, Color("#FFE042"), 2.0, true)

	# Crisp hitmarker X overlay
	if _hit_timer > 0.0:
		var a_f: float = clampf(_hit_timer / 0.16, 0.0, 1.0)
		var hc := Color(_hit_color.r, _hit_color.g, _hit_color.b, a_f)
		var hi_in: float = 5.5 * _hit_scale
		var hi_out: float = 13.5 * _hit_scale
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var d := Vector2(sx, sy)
				draw_line(c + d * hi_in, c + d * hi_out, Color(0, 0, 0, a_f * 0.7), 4.0, true)
				draw_line(c + d * hi_in, c + d * hi_out, hc, 2.2, true)


func _tick_line(a: Vector2, b: Vector2, col: Color, outline: Color, w: float) -> void:
	draw_line(a, b, outline, w + 2.0, true)
	draw_line(a, b, col, w, true)
