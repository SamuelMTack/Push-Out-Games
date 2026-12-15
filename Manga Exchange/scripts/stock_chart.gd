class_name StockChart
extends Control
## Custom real-time financial price chart for the active Manga listing.
## Draws smooth price curve, translucent area fill, opening price line,
## player Avg Buy Cost benchmark line, catalyst trigger beacons, and pulsing live dot.

var _history: Array[float] = []
var _open_price: float = 50.0
var _avg_cost: float = 0.0
var _owned: int = 0
var _catalyst_marks: Array = []
var _active_bull_wave: int = 0 # +1 bull wave, -1 bear wave, 0 none
var _accent_color: Color = UiThemeFactory.ACCENT_CYAN
var _pulse_time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func set_listing_data(listing: Dictionary, active_brief: Dictionary = {}) -> void:
	_history.clear()
	var raw_hist: Array = listing.get("history", [])
	for v in raw_hist:
		_history.append(float(v))
	_open_price = float(listing.get("open_price", 50.0))
	_avg_cost = float(listing.get("avg_cost", 0.0))
	_owned = int(listing.get("owned", 0))
	_catalyst_marks = listing.get("catalyst_marks", [])
	_accent_color = listing.get("rarity_color", UiThemeFactory.ACCENT_CYAN) as Color

	_active_bull_wave = 0
	if not active_brief.is_empty() and str(active_brief.get("state", "")) == "ACTIVE":
		_active_bull_wave = 1 if float(active_brief.get("actual_pct", 0.0)) >= 0.0 else -1
	queue_redraw()


func _process(delta: float) -> void:
	_pulse_time += delta
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 40.0 or h < 40.0:
		return

	# Subtle chart canvas frame
	var bg_col := Color("#0B101D")
	if _active_bull_wave > 0:
		bg_col = bg_col.lerp(Color("#0E2920"), 0.35 + 0.12 * sin(_pulse_time * 5.0))
	elif _active_bull_wave < 0:
		bg_col = bg_col.lerp(Color("#2B0E18"), 0.35 + 0.12 * sin(_pulse_time * 5.0))
	draw_rect(Rect2(Vector2.ZERO, size), bg_col, true)

	var pad_l: float = 10.0
	var pad_r: float = 64.0
	var pad_t: float = 12.0
	var pad_b: float = 16.0
	var plot_w: float = maxf(10.0, w - pad_l - pad_r)
	var plot_h: float = maxf(10.0, h - pad_t - pad_b)

	if _history.size() < 2:
		return

	var min_v: float = _history[0]
	var max_v: float = _history[0]
	for v in _history:
		min_v = minf(min_v, v)
		max_v = maxf(max_v, v)
	min_v = minf(min_v, _open_price)
	max_v = maxf(max_v, _open_price)
	if _owned > 0 and _avg_cost > 0.0:
		min_v = minf(min_v, _avg_cost)
		max_v = maxf(max_v, _avg_cost)

	var span: float = maxf(max_v - min_v, max_v * 0.08)
	min_v = maxf(0.0, min_v - span * 0.12)
	max_v = max_v + span * 0.14
	var full_span: float = maxf(0.01, max_v - min_v)

	var font: Font = ThemeDB.fallback_font
	var fsize: int = 10

	# Horizontal gridlines + right axis price labels
	for g in range(4):
		var frac: float = float(g) / 3.0
		var gy: float = pad_t + plot_h * frac
		var val_at: float = max_v - full_span * frac
		draw_line(Vector2(pad_l, gy), Vector2(pad_l + plot_w, gy), Color(0.24, 0.33, 0.50, 0.28), 1.0)
		draw_string(font, Vector2(pad_l + plot_w + 6.0, gy + 3.5), NumberFormatter.cash_precise(val_at), HORIZONTAL_ALIGNMENT_LEFT, pad_r - 8.0, fsize, UiThemeFactory.TEXT_MUTED)

	# Vertical time ticks
	for v_idx in range(1, 5):
		var gx: float = pad_l + plot_w * (float(v_idx) / 5.0)
		draw_line(Vector2(gx, pad_t), Vector2(gx, pad_t + plot_h), Color(0.24, 0.33, 0.50, 0.16), 1.0)

	# Open price dashed reference line
	var open_y: float = pad_t + plot_h * (1.0 - clampf((_open_price - min_v) / full_span, 0.0, 1.0))
	_draw_dashed_h(pad_l, pad_l + plot_w, open_y, Color(0.55, 0.64, 0.80, 0.42), 5.0, 5.0, 1.0)

	# Build curve points
	var last_val: float = _history[_history.size() - 1]
	var ref_val: float = _avg_cost if (_owned > 0 and _avg_cost > 0.0) else _open_price
	var is_up: bool = last_val >= ref_val
	var line_col: Color = UiThemeFactory.ACCENT_BULL if is_up else UiThemeFactory.ACCENT_BEAR

	var pts := PackedVector2Array()
	var n: int = _history.size()
	for i in range(n):
		var tx: float = float(i) / float(maxi(1, n - 1))
		var ty: float = 1.0 - clampf((_history[i] - min_v) / full_span, 0.0, 1.0)
		pts.append(Vector2(pad_l + tx * plot_w, pad_t + ty * plot_h))

	# Translucent filled area under curve using convex per-segment gradient quads
	var top_fill := Color(line_col.r, line_col.g, line_col.b, 0.24)
	var bot_fill := Color(line_col.r, line_col.g, line_col.b, 0.02)
	var base_y: float = pad_t + plot_h
	for i in range(pts.size() - 1):
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[i + 1]
		var b1 := Vector2(p1.x, base_y)
		var b0 := Vector2(p0.x, base_y)
		if p0.y < base_y - 0.5 or p1.y < base_y - 0.5:
			var quad := PackedVector2Array([p0, p1, b1, b0])
			var qcols := PackedColorArray([top_fill, top_fill, bot_fill, bot_fill])
			draw_polygon(quad, qcols)

	# Multi-pass glowing live price curve
	draw_polyline(pts, Color(line_col.r, line_col.g, line_col.b, 0.28), 6.5, true)
	draw_polyline(pts, line_col, 2.4, true)

	# Player Avg Cost horizontal benchmark line (when holding copies!)
	if _owned > 0 and _avg_cost > 0.0:
		var avg_y: float = pad_t + plot_h * (1.0 - clampf((_avg_cost - min_v) / full_span, 0.0, 1.0))
		_draw_dashed_h(pad_l, pad_l + plot_w, avg_y, UiThemeFactory.ACCENT_GOLD, 6.0, 4.0, 1.6)
		var tag_rect := Rect2(Vector2(pad_l + 4.0, clampf(avg_y - 14.0, pad_t, pad_t + plot_h - 15.0)), Vector2(106.0, 14.0))
		draw_rect(tag_rect, Color(0.11, 0.10, 0.06, 0.90), true)
		draw_rect(tag_rect, UiThemeFactory.ACCENT_GOLD, false, 1.0)
		draw_string(font, tag_rect.position + Vector2(4.0, 10.5), "AVG %s" % NumberFormatter.cash_precise(_avg_cost), HORIZONTAL_ALIGNMENT_LEFT, 98.0, 9, UiThemeFactory.ACCENT_GOLD)

	# Catalyst event trigger markers along timeline
	for m in _catalyst_marks:
		var m_idx: int = clampi(int(m.get("idx", -1)), 0, pts.size() - 1)
		var mp: Vector2 = pts[m_idx]
		var m_bull: bool = bool(m.get("bullish", true))
		var mc: Color = UiThemeFactory.ACCENT_GOLD if m_bull else UiThemeFactory.ACCENT_BEAR
		draw_line(Vector2(mp.x, pad_t), Vector2(mp.x, pad_t + plot_h), Color(mc.r, mc.g, mc.b, 0.35), 1.2)
		draw_circle(mp, 4.5, mc)
		draw_circle(mp, 2.0, Color("#0A0E18"))

	# Live pulsing beacon at rightmost point
	var tip: Vector2 = pts[pts.size() - 1]
	var pulse_r: float = 5.5 + 3.5 * (0.5 + 0.5 * sin(_pulse_time * 6.5))
	draw_circle(tip, pulse_r, Color(line_col.r, line_col.g, line_col.b, 0.30))
	draw_circle(tip, 3.8, Color("#FFFFFF"))
	draw_circle(tip, 2.3, line_col)

	# Crisp live price pill on right axis
	var pill_y: float = clampf(tip.y - 8.5, pad_t, pad_t + plot_h - 17.0)
	var pill := Rect2(Vector2(pad_l + plot_w + 2.0, pill_y), Vector2(pad_r - 4.0, 17.0))
	draw_rect(pill, line_col, true)
	draw_string(font, pill.position + Vector2(3.0, 12.0), NumberFormatter.cash_precise(last_val), HORIZONTAL_ALIGNMENT_LEFT, pad_r - 8.0, 10, UiThemeFactory.TEXT_DARK)

	# Outer border frame
	draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2(1.0, 1.0)), UiThemeFactory.BORDER_SUBTLE, false, 1.0)


func _draw_dashed_h(x0: float, x1: float, y: float, col: Color, dash: float, gap: float, width: float) -> void:
	var x: float = x0
	while x < x1:
		var seg_end: float = minf(x + dash, x1)
		draw_line(Vector2(x, y), Vector2(seg_end, y), col, width)
		x += dash + gap
