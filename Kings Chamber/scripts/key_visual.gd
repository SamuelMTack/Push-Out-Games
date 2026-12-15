class_name KeyVisual
extends Control
## Procedural ornate vector key renderer with bow silhouettes, metallic sheen, teeth, and buff auras.

var key_data: Dictionary = {}
var is_resonant_revealed: bool = false
var is_highlighted: bool = false
var tilt_angle: float = -0.22
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(data: Dictionary, resonant_revealed: bool = false, highlighted: bool = false) -> void:
	key_data = data
	is_resonant_revealed = resonant_revealed
	is_highlighted = highlighted
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if is_resonant_revealed or is_highlighted or int(key_data.get("rarity", 0)) >= GameData.Rarity.RARE:
		queue_redraw()


func _draw() -> void:
	if key_data.is_empty():
		return
	var center := size * 0.5
	var sc := minf(size.x / 108.0, size.y / 44.0)
	draw_key_icon(self, center, sc, key_data, _time, tilt_angle, is_resonant_revealed, is_highlighted)


static func draw_key_icon(
	canvas: CanvasItem,
	center: Vector2,
	scale_f: float,
	data: Dictionary,
	time_sec: float = 0.0,
	angle_rad: float = 0.0,
	resonant_glow: bool = false,
	highlighted: bool = false
) -> void:
	var main_col: Color = data.get("color_main", Color("#C99A42"))
	var acc_col: Color = data.get("color_accent", Color("#F5D88A"))
	var dark_col: Color = main_col.darkened(0.45)
	var bow_style: String = String(data.get("bow_style", "clover"))
	var teeth: int = clampi(int(data.get("teeth", 3)), 2, 5)
	var has_shield: bool = int(data.get("shields", 0)) > 0
	var has_double: bool = bool(data.get("double_roll", false))
	var has_midas: bool = bool(data.get("midas", false))
	var has_retain: bool = bool(data.get("retain", false))

	canvas.draw_set_transform(center, angle_rad, Vector2(scale_f, scale_f))

	# Resonant or highlight aura behind key
	if resonant_glow:
		var pulse := 0.55 + 0.35 * sin(time_sec * 5.2)
		canvas.draw_circle(Vector2(0.0, 0.0), 34.0, Color(1.0, 0.82, 0.32, 0.16 * pulse))
		canvas.draw_arc(Vector2(0.0, 0.0), 27.0 + pulse * 4.0, 0.0, TAU, 32, Color(1.0, 0.88, 0.45, 0.55 * pulse), 2.0, true)
	elif highlighted:
		var pulse := 0.65 + 0.30 * sin(time_sec * 6.0)
		canvas.draw_circle(Vector2(0.0, 0.0), 28.0, Color(acc_col.r, acc_col.g, acc_col.b, 0.14 * pulse))

	# Drop shadow
	var sh_off := Vector2(2.0, 3.0)
	var sh_col := Color(0.02, 0.01, 0.04, 0.55)
	canvas.draw_line(Vector2(-24.0, 0.0) + sh_off, Vector2(36.0, 0.0) + sh_off, sh_col, 7.0, true)
	canvas.draw_circle(Vector2(-28.0, 0.0) + sh_off, 14.0, sh_col)

	# --- SHAFT (stem) ---
	canvas.draw_line(Vector2(-16.0, 0.0), Vector2(38.0, 0.0), dark_col, 7.6, true)
	canvas.draw_line(Vector2(-16.0, 0.0), Vector2(37.0, 0.0), main_col, 5.4, true)
	canvas.draw_line(Vector2(-14.0, -1.3), Vector2(35.0, -1.3), acc_col, 1.8, true)

	# Decorative collar rings near bow
	for rx in [-13.0, -8.5]:
		canvas.draw_line(Vector2(rx, -5.5), Vector2(rx, 5.5), dark_col, 3.6, true)
		canvas.draw_line(Vector2(rx, -4.8), Vector2(rx, 4.8), acc_col, 2.0, true)

	# Tip cap
	canvas.draw_circle(Vector2(38.0, 0.0), 3.6, dark_col)
	canvas.draw_circle(Vector2(37.8, -0.4), 2.5, acc_col)

	# --- TEETH / BIT ---
	var start_x: float = 16.0
	var span: float = 18.0
	var step: float = span / float(maxi(1, teeth - 1))
	for i in range(teeth):
		var tx: float = start_x + float(i) * step
		var tooth_h: float = 10.0 + float((i * 7 + teeth * 3) % 3) * 3.2
		if i == teeth - 1:
			tooth_h = 14.0
		var rect_bg := Rect2(tx - 2.3, 1.5, 4.6, tooth_h + 1.2)
		var rect_fg := Rect2(tx - 1.6, 1.5, 3.2, tooth_h)
		canvas.draw_rect(rect_bg, dark_col, true)
		canvas.draw_rect(rect_fg, main_col, true)
		canvas.draw_line(Vector2(tx - 0.8, 2.5), Vector2(tx - 0.8, tooth_h), acc_col, 1.0, true)

	# --- BOW (handle) ---
	var bow_c := Vector2(-28.0, 0.0)
	match bow_style:
		"round":
			canvas.draw_circle(bow_c, 13.5, dark_col)
			canvas.draw_circle(bow_c, 11.5, main_col)
			canvas.draw_arc(bow_c, 10.2, -2.5, -0.6, 16, acc_col, 2.0, true)
			canvas.draw_circle(bow_c, 5.4, Color(0.06, 0.04, 0.08, 0.92))
		"clover":
			var offsets := [Vector2(-4.5, -6.5), Vector2(-4.5, 6.5), Vector2(4.5, -6.0), Vector2(4.5, 6.0)]
			for o in offsets:
				canvas.draw_circle(bow_c + o, 7.6, dark_col)
			for o in offsets:
				canvas.draw_circle(bow_c + o, 5.8, main_col)
				canvas.draw_circle(bow_c + o + Vector2(-1.0, -1.0), 2.3, acc_col)
			canvas.draw_circle(bow_c, 4.6, Color(0.06, 0.04, 0.08, 0.92))
		"shield":
			var pts := PackedVector2Array([
				bow_c + Vector2(-12, -12),
				bow_c + Vector2(10, -11),
				bow_c + Vector2(13, 0),
				bow_c + Vector2(10, 11),
				bow_c + Vector2(-12, 12),
				bow_c + Vector2(-15, 0),
			])
			canvas.draw_colored_polygon(pts, dark_col)
			var inner := PackedVector2Array([
				bow_c + Vector2(-9.5, -9.5),
				bow_c + Vector2(8.5, -8.8),
				bow_c + Vector2(10.5, 0),
				bow_c + Vector2(8.5, 8.8),
				bow_c + Vector2(-9.5, 9.5),
				bow_c + Vector2(-12, 0),
			])
			canvas.draw_colored_polygon(inner, main_col)
			canvas.draw_polyline(inner, acc_col, 1.5, true)
			canvas.draw_circle(bow_c, 3.8, Color(0.06, 0.04, 0.08, 0.92))
		"diamond":
			var pts := PackedVector2Array([
				bow_c + Vector2(0, -15),
				bow_c + Vector2(14, 0),
				bow_c + Vector2(0, 15),
				bow_c + Vector2(-15, 0),
			])
			canvas.draw_colored_polygon(pts, dark_col)
			var inner := PackedVector2Array([
				bow_c + Vector2(0, -12.5),
				bow_c + Vector2(11.5, 0),
				bow_c + Vector2(0, 12.5),
				bow_c + Vector2(-12.5, 0),
			])
			canvas.draw_colored_polygon(inner, main_col)
			canvas.draw_polyline(inner, acc_col, 1.8, true)
			canvas.draw_circle(bow_c, 4.5, Color(0.06, 0.04, 0.08, 0.92))
		"jester":
			var pts := PackedVector2Array([
				bow_c + Vector2(-15, -13),
				bow_c + Vector2(-2, -6),
				bow_c + Vector2(8, -14),
				bow_c + Vector2(12, 0),
				bow_c + Vector2(8, 14),
				bow_c + Vector2(-2, 6),
				bow_c + Vector2(-15, 13),
				bow_c + Vector2(-9, 0),
			])
			canvas.draw_colored_polygon(pts, main_col)
			canvas.draw_polyline(pts, acc_col, 1.8, true)
			canvas.draw_circle(bow_c + Vector2(-15, -13), 3.0, acc_col)
			canvas.draw_circle(bow_c + Vector2(-15, 13), 3.0, acc_col)
			canvas.draw_circle(bow_c + Vector2(8, -14), 2.8, acc_col)
			canvas.draw_circle(bow_c + Vector2(8, 14), 2.8, acc_col)
			canvas.draw_circle(bow_c, 3.6, Color(0.06, 0.04, 0.08, 0.92))
		"crystal":
			var pts := PackedVector2Array([
				bow_c + Vector2(-16, 0),
				bow_c + Vector2(-5, -14),
				bow_c + Vector2(11, -9),
				bow_c + Vector2(14, 0),
				bow_c + Vector2(11, 9),
				bow_c + Vector2(-5, 14),
			])
			canvas.draw_colored_polygon(pts, main_col)
			canvas.draw_polyline(pts, acc_col, 2.0, true)
			canvas.draw_line(bow_c + Vector2(-16, 0), bow_c + Vector2(14, 0), acc_col, 1.2, true)
			canvas.draw_line(bow_c + Vector2(-5, -14), bow_c + Vector2(-5, 14), Color(1, 1, 1, 0.45), 1.2, true)
		"thorn":
			canvas.draw_circle(bow_c, 12.0, dark_col)
			canvas.draw_circle(bow_c, 9.8, main_col)
			for k in range(6):
				var a := float(k) * TAU / 6.0
				var p1 := bow_c + Vector2(cos(a), sin(a)) * 8.5
				var p2 := bow_c + Vector2(cos(a), sin(a)) * 16.5
				canvas.draw_line(p1, p2, acc_col, 2.2, true)
			canvas.draw_circle(bow_c, 4.6, Color(0.06, 0.04, 0.08, 0.92))
		"crown":
			var pts := PackedVector2Array([
				bow_c + Vector2(-13, -13),
				bow_c + Vector2(-4, -7),
				bow_c + Vector2(4, -14),
				bow_c + Vector2(11, -8),
				bow_c + Vector2(11, 8),
				bow_c + Vector2(4, 14),
				bow_c + Vector2(-4, 7),
				bow_c + Vector2(-13, 13),
				bow_c + Vector2(-15, 0),
			])
			canvas.draw_colored_polygon(pts, dark_col)
			var inner := PackedVector2Array([
				bow_c + Vector2(-11, -10.5),
				bow_c + Vector2(-3.5, -5.5),
				bow_c + Vector2(3.5, -11.5),
				bow_c + Vector2(9, -6.5),
				bow_c + Vector2(9, 6.5),
				bow_c + Vector2(3.5, 11.5),
				bow_c + Vector2(-3.5, 5.5),
				bow_c + Vector2(-11, 10.5),
				bow_c + Vector2(-12.5, 0),
			])
			canvas.draw_colored_polygon(inner, main_col)
			canvas.draw_polyline(inner, acc_col, 1.8, true)
			canvas.draw_circle(bow_c, 3.8, Color("#C42646"))
		"gothic":
			var pts := PackedVector2Array([
				bow_c + Vector2(-17, 0),
				bow_c + Vector2(-6, -15),
				bow_c + Vector2(10, -10),
				bow_c + Vector2(13, 0),
				bow_c + Vector2(10, 10),
				bow_c + Vector2(-6, 15),
			])
			canvas.draw_colored_polygon(pts, dark_col)
			canvas.draw_polyline(pts, acc_col, 2.2, true)
			canvas.draw_circle(bow_c, 6.0, main_col)
			canvas.draw_circle(bow_c, 2.8, acc_col)
		"signet":
			# Grand Sun-Crown Signet
			for k in range(8):
				var a := float(k) * TAU / 8.0 + time_sec * 0.4
				var p1 := bow_c + Vector2(cos(a), sin(a)) * 10.0
				var p2 := bow_c + Vector2(cos(a), sin(a)) * 17.0
				canvas.draw_line(p1, p2, acc_col, 2.2, true)
			canvas.draw_circle(bow_c, 13.0, dark_col)
			canvas.draw_circle(bow_c, 11.0, main_col)
			canvas.draw_arc(bow_c, 9.2, 0.0, TAU, 24, acc_col, 2.0, true)
			canvas.draw_circle(bow_c, 4.6, Color("#D62848"))
			canvas.draw_circle(bow_c + Vector2(-1.2, -1.2), 1.6, Color("#FFF7D6"))
		_:
			canvas.draw_circle(bow_c, 12.0, main_col)
			canvas.draw_circle(bow_c, 5.0, Color(0.06, 0.04, 0.08, 0.92))

	# Buff overlay micro-aura dots
	if has_shield:
		canvas.draw_arc(bow_c, 16.5, 0.0, TAU, 24, Color("#7EC2E6", 0.80), 2.0, true)
	if has_double:
		canvas.draw_circle(Vector2(28.0, -9.0), 3.6, Color("#54D97D"))
		canvas.draw_circle(Vector2(36.0, -9.0), 3.6, Color("#54D97D"))
	if has_midas:
		canvas.draw_circle(Vector2(14.0, -9.5), 4.0, Color("#FFD24C"))
	if has_retain:
		canvas.draw_arc(Vector2(2.0, -8.5), 4.0, 0.0, TAU, 14, Color("#85A8FF"), 1.8, true)

	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
